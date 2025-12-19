#!/bin/bash
#
# Lone Warrior Lab - Baseline Package Installation
# Installs all required packages for scenario testing
#

set -euo pipefail

log() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $*"
}

log "Installing baseline packages for LoneWarrior Lab..."

# Update package lists
log "Updating package lists..."
apt-get update

# Install system utilities
log "Installing system utilities..."
apt-get install -y \
    curl \
    wget \
    git \
    jq \
    vim \
    tmux \
    htop \
    net-tools \
    tcpdump \
    strace \
    lsof \
    ca-certificates \
    gnupg \
    lsb-release

# Install Python and development tools
log "Installing Python and development tools..."
apt-get install -y \
    python3 \
    python3-pip \
    python3-venv \
    python3-dev \
    build-essential

# Install security and monitoring tools
log "Installing security tools..."
apt-get install -y \
    auditd \
    iptables \
    iptables-persistent \
    fail2ban

# Install Docker if not present
if ! command -v docker &> /dev/null; then
    log "Installing Docker..."

    # Add Docker's official GPG key
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    chmod a+r /etc/apt/keyrings/docker.gpg

    # Add Docker repository
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
      $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
      tee /etc/apt/sources.list.d/docker.list > /dev/null

    # Install Docker
    apt-get update
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

    # Enable and start Docker
    systemctl enable docker
    systemctl start docker
fi

# Install docker-compose standalone
if ! command -v docker-compose &> /dev/null; then
    log "Installing docker-compose..."
    curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    chmod +x /usr/local/bin/docker-compose
fi

# Install attack tools (used by scenarios)
log "Installing attack simulation tools..."
apt-get install -y \
    nmap \
    netcat \
    hydra \
    sqlmap \
    nikto \
    dirb

# Install web servers and databases (for scenarios)
log "Installing web servers and databases..."
apt-get install -y \
    nginx \
    php-fpm \
    php-mysql \
    mysql-server \
    redis-server

# Stop services by default (scenarios will start them)
log "Stopping services (scenarios will manage them)..."
systemctl stop nginx || true
systemctl disable nginx || true
systemctl stop mysql || true
systemctl disable mysql || true
systemctl stop redis-server || true
systemctl disable redis-server || true

# Enable auditd
log "Enabling auditd..."
systemctl enable auditd
systemctl start auditd

# Configure iptables defaults
log "Configuring iptables..."
iptables -P INPUT ACCEPT
iptables -P FORWARD ACCEPT
iptables -P OUTPUT ACCEPT
iptables -F
iptables -X

# Save iptables rules
netfilter-persistent save

# Create directories
log "Creating lab directories..."
mkdir -p /var/log/lonewarrior-lab
mkdir -p /var/lib/lonewarrior-lab
mkdir -p /tmp/lonewarrior-lab

# Set permissions
chmod 755 /var/log/lonewarrior-lab
chmod 755 /var/lib/lonewarrior-lab
chmod 1777 /tmp/lonewarrior-lab

# Install Python dependencies for report generation
log "Installing Python dependencies..."
pip3 install --upgrade pip
pip3 install pyyaml requests

log "Baseline package installation complete!"
log "System ready for LoneWarrior Lab scenarios"

# Display versions
log "Installed versions:"
docker --version
docker-compose --version
python3 --version
nginx -v 2>&1 | head -1
mysql --version | head -1

exit 0
