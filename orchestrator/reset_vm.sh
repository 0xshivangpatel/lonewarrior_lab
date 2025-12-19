#!/bin/bash
#
# Lone Warrior Lab - VM Reset
# Cleans up system state between scenarios
#

set -euo pipefail

log() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $*"
}

log "Starting VM reset..."

# Stop LoneWarrior
log "Stopping LoneWarrior..."
systemctl stop lonewarrior 2>/dev/null || true

# Remove LoneWarrior data (but keep binary installed)
log "Cleaning LoneWarrior data..."
rm -rf /var/lib/lonewarrior/* 2>/dev/null || true

# Reset iptables to default ACCEPT policy
log "Resetting iptables..."
iptables -P INPUT ACCEPT
iptables -P FORWARD ACCEPT
iptables -P OUTPUT ACCEPT
iptables -F
iptables -X
iptables -t nat -F
iptables -t nat -X
iptables -t mangle -F
iptables -t mangle -X

# Stop and remove all Docker containers
log "Cleaning Docker containers..."
docker stop $(docker ps -aq) 2>/dev/null || true
docker rm $(docker ps -aq) 2>/dev/null || true

# Remove Docker networks (except default)
log "Cleaning Docker networks..."
docker network ls | grep -v "bridge\|host\|none" | awk 'NR>1 {print $1}' | xargs -r docker network rm 2>/dev/null || true

# Remove Docker volumes
log "Cleaning Docker volumes..."
docker volume ls -q | xargs -r docker volume rm 2>/dev/null || true

# Stop any web servers
log "Stopping web servers..."
systemctl stop nginx 2>/dev/null || true
systemctl stop apache2 2>/dev/null || true
systemctl stop php7.4-fpm 2>/dev/null || true
systemctl stop php8.1-fpm 2>/dev/null || true

# Stop databases
log "Stopping databases..."
systemctl stop mysql 2>/dev/null || true
systemctl stop mariadb 2>/dev/null || true
systemctl stop postgresql 2>/dev/null || true
systemctl stop redis 2>/dev/null || true
systemctl stop redis-server 2>/dev/null || true

# Clean up web directories
log "Cleaning web directories..."
rm -rf /var/www/html/* 2>/dev/null || true
rm -rf /var/www/uploads 2>/dev/null || true

# Remove test users
log "Removing test users..."
for user in testuser weakuser attacker compromised; do
    if id "$user" &>/dev/null; then
        userdel -r "$user" 2>/dev/null || true
    fi
done

# Clean cron jobs
log "Cleaning cron jobs..."
for user in root www-data; do
    crontab -u "$user" -r 2>/dev/null || true
done
rm -f /etc/cron.d/scenario_* 2>/dev/null || true

# Remove SSH keys that might have been injected
log "Cleaning SSH keys..."
rm -f /root/.ssh/authorized_keys.backup 2>/dev/null || true
if [[ -f /root/.ssh/authorized_keys.backup ]]; then
    mv /root/.ssh/authorized_keys.backup /root/.ssh/authorized_keys
fi

# Clean temporary files
log "Cleaning temporary files..."
rm -rf /tmp/scenario_* 2>/dev/null || true
rm -rf /tmp/attack_* 2>/dev/null || true
rm -rf /tmp/*.php 2>/dev/null || true
rm -rf /tmp/*.sh 2>/dev/null || true

# Reset file permissions that may have been modified
log "Resetting file permissions..."
chmod 755 /var/www 2>/dev/null || true
chmod 755 /var/www/html 2>/dev/null || true

# Clear logs to reduce noise
log "Truncating logs..."
truncate -s 0 /var/log/auth.log 2>/dev/null || true
truncate -s 0 /var/log/syslog 2>/dev/null || true
journalctl --rotate
journalctl --vacuum-time=1s

# Restart essential services
log "Restarting essential services..."
systemctl restart sshd || systemctl restart ssh

# Verify system health
log "Verifying system health..."
systemctl is-active sshd || systemctl is-active ssh || {
    log "ERROR: SSH daemon failed to restart!"
    exit 1
}

if command -v docker &> /dev/null; then
    docker ps &> /dev/null || {
        log "WARNING: Docker may not be responding correctly"
    }
fi

log "VM reset complete"
exit 0
