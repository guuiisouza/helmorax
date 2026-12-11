<!-- Autor: Guilherme Lemos de Souza — Licença MIT -->
# helmorax Setup Guide: Azure VM → OpenClaw Gateway → Telegram Bot

This guide documents every step from provisioning the Azure VM to a working OpenClaw gateway with a paired Telegram bot. Sensitive values are replaced with `PLACEHOLDER` — fill in your own.

---

## Prerequisites

- Azure subscription with permissions to create: Resource Group, VM, NSG, Public IP, Key Vault
- `az` CLI installed and logged in (`az login`)
- `ssh` client (Ed25519 key pair generated locally)
- Domain/admin access to create Telegram bot (BotFather)
- Accounts for model providers: NVIDIA NIM, Google AI Studio

---

## 1. Generate SSH Key Pair (Local)

```bash
# On your local machine
ssh-keygen -t ed25519 -C "helmorax-admin" -f ~/.ssh/helmorax_ed25519
# Press Enter for no passphrase (or add one for extra security)

# Public key to paste into Azure VM creation:
cat ~/.ssh/helmorax_ed25519.pub
# → ssh-ed25519 AAAAC3... your@email
```

Save the **private key** (`~/.ssh/helmorax_ed25519`) securely — never share, never commit.

---

## 2. Create Azure Resources

### 2.1 Resource Group

```bash
az group create \
  --name <resource-group> \
  --location southbrazil
```

### 2.2 Virtual Machine

```bash
az vm create \
  --resource-group <resource-group> \
  --name <vm-name> \
  --image Ubuntu2404 \
  --size Standard_B4ms \
  --admin-username <usuario> \
  --ssh-key-values "ssh-ed25519 AAAAC3... your@email" \
  --public-ip-sku Standard \
  --nsg-rule SSH \
  --output json
```

**Note:** `Standard_B4ms` (4 vCPU, 16 GiB) chosen to avoid OOM with OpenClaw + models.

### 2.3 Restrict NSG to Your Management IP Only

Get your current public IP:

```bash
curl -s https://api.ipify.org
# → <seu-ip-publico> (exemplo)
```

Update the default SSH rule:

```bash
az network nsg rule update \
  --resource-group <resource-group> \
  --nsg-name <vm-name>NSG \
  --name default-allow-ssh \
  --source-address-prefixes "<seu-ip-publico>/32" \
  --priority 1000 \
  --output none
```

Verify:

```bash
az network nsg rule show -g <resource-group> --nsg-name <vm-name>NSG -n default-allow-ssh --query "{source:sourceAddressPrefix,port:destinationPortRange,access:access}" -o table
```

### 2.4 Get VM Public IP

```bash
az vm show -d -g <resource-group> -n <vm-name> --query publicIps -o tsv
# → <ip-publico-da-vm> (salve para SSH)
```

---

## 3. VM Bootstrap (via SSH)

### 3.1 Connect

```bash
ssh -i ~/.ssh/helmorax_ed25519 <usuario>@<ip-publico-da-vm>
```

### 3.2 Run Bootstrap Script

Copy `install.sh` from this repo to the VM, or run commands manually:

```bash
# On VM
sudo apt-get update && sudo apt-get upgrade -y

# Docker
sudo apt-get install -y ca-certificates curl gnupg lsb-release
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Add user to docker group
sudo usermod -aG docker $USER
newgrp docker  # or logout/login

# Swap (4 GiB)
sudo fallocate -l 4G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab

# SSH hardening
sudo sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
sudo sed -i 's/^#\?PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
sudo systemctl reload sshd

# OpenClaw workspace
mkdir -p ~/.openclaw/workspace
```

---

## 4. Create Telegram Bot

### 4.1 Talk to BotFather

1. Open Telegram → search `@BotFather` → `/start`
2. `/newbot` → name: `helmorax` → username: `<seu-bot>_bot` (must end in `_bot`)
3. Save the **bot token**: `123456789:ABCdefGhIJKlmNoPQRsTUVwxyZ` (placeholder)

### 4.2 Configure Bot

```bash
/setprivacy → Enable (only receives messages when mentioned)
/setjoingroups → Disable
/setuserpic → Optional: upload avatar
```

---

## 5. Get Model API Keys

### 5.1 NVIDIA NIM (Nemotron 3 Ultra)

1. Go to https://build.nvidia.com/
2. Create account / sign in
3. Navigate to Nemotron 3 Ultra → Get API Key
4. Save: `nvapi-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx` (placeholder)

### 5.2 Google AI Studio (Gemini 2.5 Flash)

1. Go to https://aistudio.google.com/
2. Get API Key → Create key in new/existing project
3. Save: `AIzaSyxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx` (placeholder)

---

## 6. Configure OpenClaw Gateway

### 6.1 Copy Example Config

```bash
# On VM
cp /path/to/helmorax/openclaw.example.json ~/.openclaw/openclaw.json
```

### 6.2 Fill in Secrets (via `openclaw config`)

```bash
# Telegram bot token
openclaw config set channels.telegram.botToken "123456789:ABCdefGhIJKlmNoPQRsTUVwxyZ"

# NVIDIA API key (for all NVIDIA models)
openclaw config set models.nvidia/nemotron-3-ultra-550b-a55b.apiKey "nvapi-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
openclaw config set models.nvidia/google/gemma-4-26b-a4b-it.apiKey "nvapi-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
openclaw config set models.nvidia/google/diffusiongemma-26b-a4b-it.apiKey "nvapi-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"

# Google AI API key
openclaw config set models.google/gemini-2.5-flash.apiKey "AIzaSyxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
```

### 6.3 Verify Config

```bash
openclaw config get models
openclaw config get channels.telegram
# Confirm secrets are set (values shown as ***)
```

---

## 7. Install & Verify Skills

```bash
# Core skills (each runs skill-vetter automatically)
openclaw skills install github
openclaw skills install skill-vetter
openclaw skills install self-improving-agent
openclaw skills install superpowers
openclaw skills install e2e

# List installed
openclaw skills list
```

---

## 8. Start Gateway & Pair Telegram

### 8.1 Start Gateway

```bash
openclaw gateway start
# Should show: "Gateway started on http://localhost:8080"
```

### 8.2 Pair Telegram (one-time)

```bash
openclaw gateway pair
# Output: "Pairing code: XXXX-YYYY-ZZZZ"
#         "Expires in 10 minutes"
```

### 8.3 Complete Pairing in Telegram

1. Open Telegram → search your bot (`@<seu-bot>_bot`)
2. Send `/start`
3. Bot replies: "Send the pairing code to link this chat."
4. Send the code: `XXXX-YYYY-ZZZZ`
5. Bot confirms: "Paired! You can now use OpenClaw."

**The pairing code is single-use, expires in 10 minutes — never share, never commit.**

---

## 9. Test End-to-End

In Telegram chat with your bot:

```
Oi
```

Expected: Bot replies in Portuguese.

```
Qual a capital da França?
```

Expected: "Paris."

Send an image → Bot describes it (Gemini 2.5 Flash).

```
Crie um script Python que faça X
```

Expected: Code response (Nemotron 3 Ultra).

---

## 10. Optional: Run as systemd Service (Production)

Create `/etc/systemd/system/openclaw-gateway.service`:

```ini
[Unit]
Description=OpenClaw Gateway
After=network-online.target docker.service
Wants=network-online.target docker.service

[Service]
Type=simple
User=gui
Group=docker
WorkingDirectory=~/.openclaw/workspace
ExecStart=/usr/local/bin/openclaw gateway start
Restart=always
RestartSec=10
Environment=PATH=/usr/local/bin:/usr/bin:/bin
# Secrets loaded from openclaw.json (managed by openclaw config)

[Install]
WantedBy=multi-user.target
```

Enable:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now openclaw-gateway
sudo systemctl status openclaw-gateway
```

---

## 11. Backup & Recovery

### What to Back Up

| Item | Location | Frequency |
|------|----------|-----------|
| OpenClaw config (with secrets) | `~/.openclaw/openclaw.json` | After every change |
| Workspace data | `~/.openclaw/workspace/` | Daily |
| SSH keys | `~/.ssh/` | Once (rotate annually) |
| Azure Key Vault secrets | Azure portal / `az keyvault secret backup` | After every rotation |

### Recovery Procedure

1. Provision new VM (same steps 1–3)
2. Restore `openclaw.json` and workspace
3. `openclaw gateway start` → `openclaw gateway pair`
4. Re-pair Telegram (new pairing code)

---

## 12. Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| `OOM Killed` | 4 GiB VM too small | Resize to `Standard_B4ms` (16 GiB) + swap |
| `Model 404` | Google renamed model | Update `openclaw.json`: `google/gemini-3.5-flash-lite` |
| `Skill 429` | Missing API key (Brave Search) | Set `BRAVE_API_KEY` or use `web_fetch` |
| `Gateway conflict` | Two agents on same port | Separate Docker networks/ports per agent |
| `Telegram no reply` | Pairing expired / wrong chat | Re-run `openclaw gateway pair` |
| `SSH refused` | NSG rule wrong IP | Update NSG source prefix to current IP |

---

## 13. Security Checklist (Post-Setup)

- [ ] NSG inbound 22/tcp → **only your management IP**
- [ ] SSH: key-only, root login disabled, Ed25519
- [ ] All secrets in `openclaw.json` via `openclaw config` (not plaintext)
- [ ] Telegram `dmPolicy: pairing`, `groupPolicy: allowlist`
- [ ] Tool profile: `coding` only (exec/network require explicit grant)
- [ ] Skill Vetter runs on every install
- [ ] Docker container: non-root, read-only, no-new-privileges
- [ ] Automatic Ubuntu security updates enabled
- [ ] Azure Defender for Cloud on VM
- [ ] Boot Diagnostics enabled

---

## File Reference

| File | Purpose |
|------|---------|
| `install.sh` | Automated Azure + VM bootstrap |
| `openclaw.example.json` | Config template with placeholders |
| `AGENTS.md` | Workspace conventions |
| `SKILLS.md` | Installed skills documentation |
| `AZURE_SECURITY.md` | NSG rules, policies, hardening |
| `docs/SETUP_GUIDE.md` | This file |

---

*Last updated: 2026-12-11*
*Gateway: helmorax*
*Author: Guilherme Lemos de Souza*