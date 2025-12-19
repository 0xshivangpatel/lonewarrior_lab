#!/bin/bash
#
# Scenario 1: Web Server Misconfiguration - Teardown
# Cleans up scenario-specific changes
#

set -euo pipefail

log() {
    echo "[TEARDOWN] $*"
}

log "Cleaning up Scenario 1: Web Server Misconfiguration"

# Stop services
log "Stopping services..."
systemctl stop nginx 2>/dev/null || true
systemctl stop php8.1-fpm 2>/dev/null || true
systemctl stop redis-server 2>/dev/null || true

# Disable services
systemctl disable nginx 2>/dev/null || true
systemctl disable php8.1-fpm 2>/dev/null || true
systemctl disable redis-server 2>/dev/null || true

# Remove web content
log "Removing web content..."
rm -rf /var/www/html/* 2>/dev/null || true
rm -rf /var/www/files 2>/dev/null || true

# Remove Nginx configuration
log "Removing Nginx configuration..."
rm -f /etc/nginx/sites-enabled/vulnerable-app 2>/dev/null || true
rm -f /etc/nginx/sites-available/vulnerable-app 2>/dev/null || true

# Restore default Redis config
log "Restoring Redis configuration..."
if [[ -f /etc/redis/redis.conf.orig ]]; then
    mv /etc/redis/redis.conf.orig /etc/redis/redis.conf
fi

# Clean temporary files
log "Cleaning temporary files..."
rm -f /tmp/webshell.php 2>/dev/null || true
rm -f /tmp/nmap_scan.txt 2>/dev/null || true
rm -f /tmp/evil.cron 2>/dev/null || true

log "Scenario 1 teardown complete"
exit 0
