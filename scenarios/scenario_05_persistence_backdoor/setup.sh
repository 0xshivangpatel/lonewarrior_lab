#!/bin/bash
#
# Scenario 5: Stealth Persistence - Setup
# Normal server with some background processes
#

set -euo pipefail

log() {
    echo "[SETUP] $*"
}

log "Setting up Scenario 5: Stealth Persistence & Backdoors"

# This scenario simulates a "normal" server that gets compromised
# Minimal setup - mostly just ensure baseline services

# Ensure SSH is running
systemctl start sshd || systemctl start ssh
systemctl enable sshd || systemctl enable ssh

# Create a normal user (simulating legitimate user)
log "Creating normal user account..."
useradd -m -s /bin/bash normaluser 2>/dev/null || log "User already exists"
echo "normaluser:NormalPass2023" | chpasswd

# Backup SSH authorized_keys (for restoration)
if [[ -f /root/.ssh/authorized_keys ]]; then
    cp /root/.ssh/authorized_keys /root/.ssh/authorized_keys.backup
fi

# Create some normal cron jobs
log "Creating normal cron jobs..."
crontab -l > /tmp/crontab.backup 2>/dev/null || true
(crontab -l 2>/dev/null; echo "0 2 * * * /usr/bin/apt-get update") | crontab -

# Start some normal background services
systemctl start cron 2>/dev/null || systemctl start crond 2>/dev/null || true

log "Scenario 5 setup complete!"
log "Normal services running:"
log "  - SSH server"
log "  - Cron daemon"
log "  - Normal user: normaluser"
log "This scenario tests detection of stealth persistence mechanisms"

exit 0
