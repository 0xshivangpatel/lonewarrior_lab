#!/bin/bash
#
# Scenario 2: SSH Bruteforce & Lateral - Teardown
# Cleans up scenario-specific changes
#

set -euo pipefail

log() {
    echo "[TEARDOWN] $*"
}

log "Cleaning up Scenario 2: SSH Bruteforce & Lateral Movement"

# Remove test user
log "Removing test user..."
userdel -r testuser 2>/dev/null || true

# Stop and remove Docker container
log "Removing Docker container..."
docker stop vulnerable-app 2>/dev/null || true
docker rm vulnerable-app 2>/dev/null || true

# Restore SSH configuration
log "Restoring SSH configuration..."
if [[ -f /etc/ssh/sshd_config.backup ]]; then
    mv /etc/ssh/sshd_config.backup /etc/ssh/sshd_config
    systemctl restart sshd || systemctl restart ssh
fi

# Clean temporary files
log "Cleaning temporary files..."
rm -f /tmp/passwords.txt 2>/dev/null || true
rm -f /tmp/attacker_key* 2>/dev/null || true

log "Scenario 2 teardown complete"
exit 0
