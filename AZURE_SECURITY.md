<!-- Autor: Guilherme Lemos de Souza — Licença MIT -->
# Azure Security Rules for helmorax

This document defines the security baseline for the helmorax Azure VM running the OpenClaw gateway. All rules are enforced via Azure Policy, NSG, UFW, and VM hardening.

## Network Security Group (NSG)

**Resource:** `${VM_NAME}NSG` (attached to VM NIC)

| Rule Name | Direction | Priority | Source | Destination | Port | Protocol | Action | Description |
|-----------|-----------|----------|--------|-------------|------|----------|--------|-------------|
| `allow-ssh-mgmt` | Inbound | 100 | `${MY_MANAGEMENT_IP}` (single IP/32) | Any | 22 | TCP | Allow | SSH admin access from approved IP only |
| `deny-all-other-inbound` | Inbound | 4096 | * | * | * | * | Deny | Implicit deny (default) |
| `allow-outbound-models` | Outbound | 100 | Any | `api.nvidia.com`, `generativelanguage.googleapis.com` | 443 | TCP | Allow | Model API endpoints (NVIDIA, Google) |
| `allow-outbound-telegram` | Outbound | 110 | Any | `api.telegram.org` | 443 | TCP | Allow | Telegram Bot API (long polling) |
| `allow-outbound-github` | Outbound | 120 | Any | `api.github.com`, `github.com` | 443 | TCP | Allow | GitHub API, git operations |
| `allow-outbound-skills` | Outbound | 130 | Any | `registry.openclaw.ai`, `raw.githubusercontent.com` | 443 | TCP | Allow | Skill registry, skill source |
| `allow-outbound-docker` | Outbound | 140 | Any | `download.docker.com`, `registry-1.docker.io`, `auth.docker.io` | 443 | TCP | Allow | Docker image pulls |
| `allow-outbound-apt` | Outbound | 150 | Any | `archive.ubuntu.com`, `security.ubuntu.com` | 80, 443 | TCP | Allow | Ubuntu package updates |
| `allow-outbound-tailscale` | Outbound | 160 | Any | `*.tailscale.com`, `controlplane.tailscale.com` | 443, 3478 | TCP, UDP | Allow | Tailscale mesh VPN (control + DERP) |
| `deny-all-other-outbound` | Outbound | 4096 | * | * | * | * | Deny | Explicit deny for defense in depth |

> **Note:** Outbound rules are allow-listed by FQDN where possible. If Azure Firewall is added later, use FQDN tags.

**No inbound rule for dashboard port (18789)** — Dashboard is exposed exclusively via **Tailscale Serve** over the mesh VPN. No public Azure port, no NSG rule, no Cloudflare Tunnel.

## SSH Hardening (VM level)

Enforced via `install.sh` and validated by Azure Policy:

```ssh
# /etc/ssh/sshd_config.d/99-helmorax-hardening.conf
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
AuthenticationMethods publickey
PermitEmptyPasswords no
ChallengeResponseAuthentication no
UsePAM yes
X11Forwarding no
AllowAgentForwarding no
AllowTcpForwarding no
GatewayPorts no
PermitTunnel no
ClientAliveInterval 300
ClientAliveCountMax 2
MaxAuthTries 3
LoginGraceTime 30
Banner /etc/ssh/banner
```

**Key type:** Ed25519 only (generated locally, public key baked into VM at creation).

## Host Firewall (UFW)

Configured via `install.sh` and `setup-guide.md`:

```bash
# UFW default policies
ufw default deny incoming
ufw default allow outgoing

# Allow SSH from management IP only
ufw allow from ${MY_MANAGEMENT_IP%/32} to any port 22 proto tcp

# Allow all traffic on Tailscale interface
ufw allow in on tailscale0
ufw allow out on tailscale0

# Enable UFW
ufw --force enable
```

**Rules Summary:**

| Rule | Interface | Source | Port | Protocol | Action |
|------|-----------|--------|------|----------|--------|
| Allow SSH | eth0 | ${MY_MANAGEMENT_IP%/32} | 22 | TCP | Allow |
| Allow All | tailscale0 | Any | Any | Any | Allow |
| Deny All Other | eth0 | Any | Any | Any | Deny (default) |

## OpenClaw Security Hardening

**Elevated Tools & Browser Control:** Disabled by default in `openclaw.json`:

```json
{
  "tools": {
    "exec": {"allow": false},
    "process": {"allow": false},
    "browser": {"allow": false},
    "network": {"allow": false}
  },
  "browser": {
    "enabled": false
  }
}
```

**Security Audit:** `openclaw security audit --deep` runs clean with zero alerts.

## Azure Policy Assignments (subscription or management group scope)

| Policy | Effect | Parameters |
|--------|--------|------------|
| `Require SSH key authentication on Linux VMs` | Deny | — |
| `Disable password authentication for Linux VMs` | Deny | — |
| `Restrict NSG inbound rules to specific IPs` | Deny | `allowedIps: ["${MY_MANAGEMENT_IP}"]` |
| `Require disk encryption (OS + data)` | Audit | — |
| `Require Boot Diagnostics` | DeployIfNotExists | — |
| `Require Microsoft Defender for Cloud on VMs` | DeployIfNotExists | — |
| `Audit VMs without automatic OS patching` | Audit | — |

## Identity & Access

| Principle | Implementation |
|-----------|----------------|
| **Least privilege** | VM uses a **user-assigned managed identity** with only `Microsoft.ContainerRegistry/registries/pull` (if using ACR) and `Microsoft.KeyVault/vaults/secrets/get` (for secrets). No `Contributor` or `Owner` roles. |
| **No shared credentials** | Each admin uses their own Azure AD account with `Virtual Machine Administrator Login` RBAC role (time-bound via PIM if available). |
| **Secret storage** | All secrets (Telegram token, model API keys) in **Azure Key Vault** (Premium, HSM-backed). OpenClaw reads via managed identity. **Never in VM, never in config files, never in Docker image.** |

## VM Hardening Checklist

- [ ] Ubuntu 24.04 LTS (minimal install)
- [ ] Automatic security updates: `apt install unattended-upgrades && dpkg-reconfigure -plow unattended-upgrades` (configured for security-only updates)
- [ ] Auditd installed and configured (`/etc/audit/rules.d/helmorax.rules`)
- [ ] Fail2ban for SSH (redundant with NSG, but defense in depth)
- [ ] `sudo` requires password, `NOPASSWD` only for `docker` group commands
- [ ] `/tmp` mounted `noexec,nodev,nosuid`
- [ ] Kernel hardening via `sysctl.d/99-helmorax.conf` (IPv6 disable if unused, TCP SYN cookies, etc.)
- [ ] Docker daemon: `userns-remap`, `live-restore`, `no-new-privileges` default
- [ ] OpenClaw container: `read-only`, `cap-drop=ALL`, `security-opt=no-new-privileges`, `user=10001:10001`
- [ ] Tailscale installed, `tailscale up --ssh`, `tailscale serve --bg 18789` for dashboard
- [ ] UFW firewall configured (SSH from management IP only, all traffic on tailscale0 allowed)
- [ ] OpenClaw elevated tools disabled (`exec`, `process`, `browser`, `network` = false)
- [ ] OpenClaw browser control disabled
- [ ] `openclaw security audit --deep` passes with zero alerts

## Monitoring & Alerting (Azure Monitor)

| Alert | Condition | Action |
|-------|-----------|--------|
| `SSH brute force` | >5 failed logins in 5 min | Email + Teams webhook |
| `NSG rule change` | Any NSG rule modified | Email |
| `VM CPU > 90%` | 15 min average | Email |
| `VM Memory > 85%` | 15 min average | Email |
| `Disk space < 10%` | — | Email |
| `OpenClaw gateway down` | Custom log query (heartbeat missing 5 min) | Email + PagerDuty |
| `Key Vault secret access anomaly` | Unusual access pattern | Email |
| `Tailscale peer disconnected` | VM offline > 10 min | Email |

## Incident Response

1. **Compromised SSH key** → Revoke in Azure AD, rotate VM key via `az vm user update`, update NSG source IP if needed.
2. **Suspected container escape** → `docker stop $(docker ps -q)`, snapshot disk, redeploy from clean image.
3. **Secret leak** → Rotate in Key Vault immediately, revoke old, audit access logs.
4. **NSG misconfiguration** → Azure Policy auto-denies; if bypassed, `az network nsg rule list` + revert.
5. **Tailscale compromise** → Revoke device in Tailscale admin console, rotate auth keys, review ACLs.

## Change Management

- All infra changes via **Terraform** (planned) or Azure CLI with `--output json` logged.
- No manual `az` commands in production without PR/approval (enforced by policy).
- NSG rule changes require **two-person approval** (documented in ticket).
- Tailscale ACL changes reviewed before apply.

---

*Last reviewed: 2026-12-11*
*Owner: Guilherme Lemos de Souza*
*Gateway: helmorax*