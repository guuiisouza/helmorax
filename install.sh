#!/usr/bin/env bash
# Autor: Guilherme Lemos de Souza — Licença MIT
# helmorax - OpenClaw on Azure VM installation script
# Run as root or with sudo on a fresh Ubuntu 24.04 LTS VM

set -euo pipefail

# ============================================================================
# CONFIGURATION (edit before running)
# ============================================================================
AZURE_REGION="southbrazil"           # Azure region for lowest latency
VM_SIZE="Standard_B4ms"              # 4 vCPU, 16 GiB (avoids OOM)
RESOURCE_GROUP="<resource-group>"
VM_NAME="<vm-name>"
ADMIN_USER="<usuario>"                     # non-root user for OpenClaw
SSH_PUBLIC_KEY="YOUR_ED25519_PUBLIC_KEY_HERE"  # paste your ~/.ssh/id_ed25519.pub
MY_MANAGEMENT_IP="YOUR_HOME_OFFICE_IP/32"      # CIDR for NSG rule (port 22)
# ============================================================================

log() { echo -e "\033[1;32m[$(date '+%H:%M:%S')]\033[0m $*"; }
err() { echo -e "\033[1;31m[ERROR]\033[0m $*" >&2; }

# ---------------------------------------------------------------------------
# 1. Azure resources (run locally with az CLI, not on the VM)
# ---------------------------------------------------------------------------
create_azure_resources() {
    log "Creating resource group..."
    az group create --name "$RESOURCE_GROUP" --location "$AZURE_REGION"

    log "Creating VM with SSH key..."
    az vm create \
        --resource-group "$RESOURCE_GROUP" \
        --name "$VM_NAME" \
        --image Ubuntu2404 \
        --size "$VM_SIZE" \
        --admin-username "$ADMIN_USER" \
        --ssh-key-values "$SSH_PUBLIC_KEY" \
        --public-ip-sku Standard \
        --nsg-rule SSH \
        --output none

    log "Restricting NSG rule to management IP only..."
    az network nsg rule update \
        --resource-group "$RESOURCE_GROUP" \
        --nsg-name "${VM_NAME}NSG" \
        --name "default-allow-ssh" \
        --source-address-prefixes "$MY_MANAGEMENT_IP" \
        --priority 1000 \
        --output none

    log "Azure resources done. VM public IP:"
    az vm show -d -g "$RESOURCE_GROUP" -n "$VM_NAME" --query publicIps -o tsv
}

# ---------------------------------------------------------------------------
# 2. VM bootstrap (run ON the VM via SSH)
# ---------------------------------------------------------------------------
bootstrap_vm() {
    log "Updating system..."
    apt-get update && apt-get upgrade -y

    log "Installing Docker..."
    apt-get install -y ca-certificates curl gnupg lsb-release
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
        > /etc/apt/sources.list.d/docker.list
    apt-get update
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

    log "Adding user to docker group..."
    usermod -aG docker "$ADMIN_USER"

    log "Configuring swap (4 GiB)..."
    fallocate -l 4G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab

    log "Hardening SSH..."
    sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
    sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
    sed -i 's/^#\?PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
    systemctl reload sshd

    log "Installing UFW firewall..."
    apt-get install -y ufw
    ufw default deny incoming
    ufw default allow outgoing
    # Allow SSH from management IP only (strip /32 from CIDR)
    MGMT_IP="${MY_MANAGEMENT_IP%/32}"
    ufw allow from "$MGMT_IP" to any port 22 proto tcp
    # Allow all traffic on Tailscale interface
    ufw allow in on tailscale0
    ufw allow out on tailscale0
    ufw --force enable

    log "Configuring automatic security updates (security-only)..."
    apt-get install -y unattended-upgrades
    # Configure unattended-upgrades for security-only updates
    cat > /etc/apt/apt.conf.d/50unattended-upgrades <<'EOF'
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}-security";
};
Unattended-Upgrade::AutoFixInterruptedDpkg "true";
Unattended-Upgrade::MinimalSteps "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "false";
EOF
    cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

    log "Installing Docker..."
    apt-get install -y ca-certificates curl gnupg lsb-release
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
        > /etc/apt/sources.list.d/docker.list
    apt-get update
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

    log "Adding user to docker group..."
    usermod -aG docker "$ADMIN_USER"

    log "Configuring swap (4 GiB)..."
    fallocate -l 4G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab

    log "Hardening SSH..."
    sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
    sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
    sed -i 's/^#\?PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
    systemctl reload sshd

    log "Installing UFW firewall..."
    apt-get install -y ufw
    ufw default deny incoming
    ufw default allow outgoing
    MGMT_IP="${MY_MANAGEMENT_IP%/32}"
    ufw allow from "$MGMT_IP" to any port 22 proto tcp
    ufw allow in on tailscale0
    ufw allow out on tailscale0
    ufw --force enable

    log "Configuring automatic security updates (security-only)..."
    apt-get install -y unattended-upgrades
    cat > /etc/apt/apt.conf.d/50unattended-upgrades <<'EOF'
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}-security";
};
Unattended-Upgrade::AutoFixInterruptedDpkg "true";
Unattended-Upgrade::MinimalSteps "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "false";
EOF
    cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

    log "Configuring swap (4 GiB)..."
    fallocate -l 4G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab

    log "Hardening SSH..."
    sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
    sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
    sed -i 's/^#\?PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
    systemctl reload sshd

    log "Installing Tailscale..."
    curl -fsSL https://tailscale.com/install.sh | sh
    # Run: sudo tailscale up --ssh (interactive auth)

    log "Installing OpenClaw Gateway..."
    # Assumes you have a way to get the OpenClaw installer (npm, binary, etc.)
    # Example via npm (adjust version/tag as needed):
    # npm install -g @openclaw/gateway@latest
    # openclaw init --workspace /home/$ADMIN_USER/.openclaw/workspace

    log "Creating OpenClaw workspace directory..."
    mkdir -p /home/$ADMIN_USER/.openclaw/workspace
    chown -R $ADMIN_USER:$ADMIN_USER /home/$ADMIN_USER/.openclaw

    log "VM bootstrap complete. Next steps:"
    echo "  1. Run: sudo tailscale up --ssh"
    echo "  2. Run: sudo tailscale serve --bg 18789  # dashboard via Tailscale Serve"
    echo "  3. Copy openclaw.example.json to openclaw.json and fill in secrets"
    echo "  4. Run: openclaw config set channels.telegram.botToken \"YOUR_TOKEN\""
    echo "  5. Run: openclaw config set models.nvidia/nemotron-3-ultra-550b-a55b.apiKey \"YOUR_KEY\""
    echo "  6. Run: openclaw config set models.google/gemini-2.5-flash.apiKey \"YOUR_KEY\""
    echo "  7. Run: openclaw config set models.nvidia/nemotron-3-ultra-550b-a55b.reasoning low"
    echo "  8. Run: openclaw config set models.google/gemini-2.5-flash.autoAnalyzeImages true"
    echo "  9. Run: openclaw config set webSearch.provider duckduckgo"
    echo "  10. Run: openclaw config set webSearch.webFetchEnabled true"
    echo "  11. Run: openclaw config set tools.profile coding"
    echo "  12. Run: openclaw config set tools.exec.allow false"
    echo "  13. Run: openclaw config set tools.process.allow false"
    echo "  14. Run: openclaw config set tools.browser.allow false"
    echo "  15. Run: openclaw config set tools.network.allow false"
    echo "  16. Run: openclaw config set browser.enabled false"
    echo "  17. Run: openclaw config set stt.provider faster-whisper"
    echo "  18. Run: openclaw config set tts.provider microsoft"
    echo "  19. Run: openclaw config set tts.providers.microsoft.voice pt-BR-ThalitaMultilingualNeural"
    echo "  20. Run: openclaw config set tts.auto inbound"
    echo "  21. Run: openclaw config set tts.mode final"
    echo "  22. Install skills: openclaw skills install github skill-vetter self-improving-agent superpowers e2e resume-cv-builder voice-stt-tts"
    echo "  23. Start gateway: openclaw gateway start"
    echo "  24. Run security audit: openclaw security audit --deep"
    echo "  25. Pair Telegram: openclaw gateway pair"
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
case "${1:-}" in
    azure)
        create_azure_resources
        ;;
    vm)
        bootstrap_vm
        ;;
    *)
        echo "Usage: $0 {azure|vm}"
        echo "  azure  - run locally to create Azure VM + NSG"
        echo "  vm     - run on the VM via SSH to bootstrap"
        exit 1
        ;;
esac