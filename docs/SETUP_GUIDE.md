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
- Tailscale account (for dashboard access via Tailscale Serve)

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

### 2.5 Tailscale Setup (for Dashboard Access)

```bash
# On VM (after SSH)
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up --ssh
# Authenticate via the URL shown

# On your local machine
tailscale up
# Now you can reach the VM via Tailscale IP

# Enable Tailscale Serve for OpenClaw dashboard (port 18789)
sudo tailscale serve --bg 18789
# Dashboard available at: http://<tailscale-ip>:18789 (only over Tailscale)
```

**No Azure NSG rule needed for dashboard port** — Tailscale mesh VPN handles access with ACLs.

---

## 3. VM Bootstrap (via SSH)

### 3.1 Connect

```bash
ssh -i ~/.ssh/helmorax_ed25519 <usuario>@<ip-publico-da-vm>
# Or via Tailscale:
ssh -i ~/.ssh/helmorax_ed25519 <usuario>@<tailscale-ip>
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

# UFW firewall (SSH from management IP only, Tailscale interface open)
sudo apt-get install -y ufw
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow from <seu-ip-publico> to any port 22 proto tcp
sudo ufw allow in on tailscale0
sudo ufw allow out on tailscale0
sudo ufw --force enable

# Automatic security updates (security-only)
sudo apt-get install -y unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades
# Edit /etc/apt/apt.conf.d/50unattended-upgrades to enable only security updates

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

### 6.3 Configure Models, Tools, and Features

```bash
# Default reasoning: low (balanced effort)
openclaw config set models.nvidia/nemotron-3-ultra-550b-a55b.reasoning low

# Image model: auto-analyze received images
openclaw config set models.google/gemini-2.5-flash.autoAnalyzeImages true

# Web search: DuckDuckGo with web_fetch enabled
openclaw config set webSearch.provider duckduckgo
openclaw config set webSearch.webFetchEnabled true

# Tool profile: coding (restricted)
openclaw config set tools.profile coding

# Security: elevated tools and browser control DISABLED by default
openclaw config set tools.exec.allow false
openclaw config set tools.process.allow false
openclaw config set tools.browser.allow false
openclaw config set tools.network.allow false
openclaw config set browser.enabled false

# Voice: faster-whisper STT + Edge TTS, pt-BR-ThalitaMultilingualNeural, audio-only-on-audio-inbound
openclaw config set stt.provider faster-whisper
openclaw config set tts.provider microsoft
openclaw config set tts.providers.microsoft.voice pt-BR-ThalitaMultilingualNeural
openclaw config set tts.auto inbound
openclaw config set tts.mode final
```

### 6.4 Verify Config

```bash
openclaw config get models
openclaw config get channels.telegram
openclaw config get stt
openclaw config get tts
openclaw config get webSearch
openclaw config get tools.profile
openclaw config get tools.exec.allow
openclaw config get tools.process.allow
openclaw config get tools.browser.allow
openclaw config get tools.network.allow
openclaw config get browser.enabled
# Confirm secrets are set (values shown as ***)
```

### 6.5 Security Audit

```bash
# Run deep security audit - should pass with zero alerts
openclaw security audit --deep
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
openclaw skills install resume-cv-builder
openclaw skills install voice-stt-tts

# List installed
openclaw skills list
```

---

## 8. Start Gateway & Pair Telegram

### 8.1 Start Gateway

```bash
openclaw gateway start
# Should show: "Gateway started on http://localhost:18789"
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

Expected: "Paris." (simple factual question → direct 1-2 sentence answer)

Send an image → Bot describes it automatically (Gemini 2.5 Flash auto-analyze).

```
Crie um script Python que faça X
```

Expected: Code response (Nemotron 3 Ultra). For large tasks: plans steps first, reviews reasoning, then delivers complete response.

Send an audio message → Bot transcribes (STT, faster-whisper), processes, replies in audio (TTS, Edge pt-BR-ThalitaMultilingualNeural, no emojis in speech).

---

## 10. Access Dashboard via Tailscale Serve

```bash
# On your local machine (with Tailscale up)
# Dashboard URL: http://<tailscale-vm-ip>:18789
# Or via Tailscale MagicDNS: http://<vm-name>.ts.net:18789
```

**No Azure public IP, no NSG rule, no port forwarding needed.**

---

## 11. Optional: Run as systemd Service (Production)

Create `/etc/systemd/system/openclaw-gateway.service`:

```ini
[Unit]
Description=OpenClaw Gateway
After=network-online.target docker.service tailscale.service
Wants=network-online.target docker.service tailscale.service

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

## 12. Backup & Recovery

### What to Back Up

| Item | Location | Frequency |
|------|----------|-----------|
| OpenClaw config (with secrets) | `~/.openclaw/openclaw.json` | After every change |
| Workspace data | `~/.openclaw/workspace/` | Daily |
| SSH keys | `~/.ssh/` | Once (rotate annually) |
| Azure Key Vault secrets | Azure portal / `az keyvault secret backup` | After every rotation |
| Tailscale state | `/var/lib/tailscale/` | Before major changes |

### Recovery Procedure

1. Provision new VM (same steps 1–3)
2. Install Tailscale, `tailscale up --ssh`
3. Restore `openclaw.json` and workspace
4. `openclaw gateway start` → `openclaw gateway pair`
5. Re-pair Telegram (new pairing code)

---

## 13. Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| `OOM Killed` | 4 GiB VM too small | Resize to `Standard_B4ms` (16 GiB) + swap |
| `Model 404` | Google renamed model | Update `openclaw.json`: `google/gemini-3.5-flash-lite` |
| `Skill 429` | Missing API key (Brave Search) | Switched to DuckDuckGo; ensure `webFetchEnabled: true` |
| `Gateway conflict` | Two agents on same port | Separate Docker networks/ports per agent |
| `Telegram no reply` | Pairing expired / wrong chat | Re-run `openclaw gateway pair` |
| `SSH refused` | NSG rule wrong IP | Update NSG source prefix to current IP |
| `Dashboard unreachable` | Tailscale down / Serve not running | `tailscale up --ssh`; `sudo tailscale serve --bg 18789` |
| `TTS not working` | Wrong voice/provider config | Verify `tts.providers.microsoft.voice = pt-BR-ThalitaMultilingualNeural` |
| `Images not auto-analyzed` | `autoAnalyzeImages` not set | `openclaw config set models.google/gemini-2.5-flash.autoAnalyzeImages true` |
| `STT not working` | faster-whisper not installed | `pip install faster-whisper` or check skill install |
| `exec/process/browser/tools blocked` | Elevated tools disabled by default | Enable per-tool via `openclaw config set tools.<tool>.allow true` (requires explicit grant) |

---

## 14. Security Checklist (Post-Setup)

- [ ] NSG inbound 22/tcp → **only your management IP**
- [ ] SSH: key-only, root login disabled, Ed25519
- [ ] All secrets in `openclaw.json` via `openclaw config` (not plaintext)
- [ ] Telegram `dmPolicy: pairing`, `groupPolicy: allowlist`
- [ ] Tool profile: `coding` only (exec/network require explicit grant)
- [ ] Skill Vetter runs on every install
- [ ] Docker container: non-root, read-only, no-new-privileges
- [ ] Automatic Ubuntu security updates enabled (unattended-upgrades, security-only)
- [ ] Azure Defender for Cloud on VM
- [ ] Boot Diagnostics enabled
- [ ] Tailscale ACLs restrict dashboard access
- [ ] **No public Azure ports for dashboard** (Tailscale Serve only)
- [ ] Web search: DuckDuckGo (no Brave API key needed)
- [ ] Voice: STT (faster-whisper) on audio inbound, TTS (Edge pt-BR-ThalitaMultilingualNeural) only on audio inbound
- [ ] UFW firewall: SSH from management IP only, Tailscale interface open
- [ ] OpenClaw elevated tools disabled (`exec`, `process`, `browser`, `network` = false)
- [ ] OpenClaw browser control disabled
- [ ] `openclaw security audit --deep` passes with zero alerts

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