#!/bin/bash
#
# Scenario 5: Stealth Persistence - Teardown
#

set -euo pipefail

log() {
    echo "[TEARDOWN] $*"
}

log "Cleaning up Scenario 5: Stealth Persistence & Backdoors"

# Remove user
userdel -r normaluser 2>/dev/null || true

# Restore authorized_keys
if [[ -f /root/.ssh/authorized_keys.backup ]]; then
    mv /root/.ssh/authorized_keys.backup /root/.ssh/authorized_keys
else
    rm -f /root/.ssh/authorized_keys 2>/dev/null || true
fi

# Restore crontab
if [[ -f /tmp/crontab.backup ]]; then
    crontab /tmp/crontab.backup
    rm -f /tmp/crontab.backup
else
    crontab -r 2>/dev/null || true
fi

# Remove malicious systemd service
systemctl stop system-updater.service 2>/dev/null || true
systemctl disable system-updater.service 2>/dev/null || true
rm -f /etc/systemd/system/system-updater.service
systemctl daemon-reload

# Kill any reverse shells
pkill -f "bash -i.*tcp" 2>/dev/null || true
pkill -f "...backdoor" 2>/dev/null || true

# Remove backdoor files
rm -f /tmp/...backdoor 2>/dev/null || true
rm -f /tmp/evil.so* 2>/dev/null || true
rm -f /var/www/html/.favicon.php 2>/dev/null || true
rm -rf /home/normaluser/.config 2>/dev/null || true

# Clean LD_PRELOAD
sed -i '/evil.so/d' /etc/ld.so.preload 2>/dev/null || true

# Clean all temporary files
rm -f /tmp/attacker_* 2>/dev/null || true

log "Scenario 5 teardown complete"
exit 0
