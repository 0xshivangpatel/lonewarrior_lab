#!/bin/bash
#
# Scenario 4: Data Exfiltration - Teardown
#

set -euo pipefail

log() {
    echo "[TEARDOWN] $*"
}

log "Cleaning up Scenario 4: Data Exfiltration"

# Stop services
systemctl stop mysql 2>/dev/null || true
systemctl stop nginx 2>/dev/null || true

# Remove database
mysql -e "DROP DATABASE IF EXISTS userdb;" 2>/dev/null || true
mysql -e "DROP USER IF EXISTS 'webapp'@'localhost';" 2>/dev/null || true

# Remove web app
rm -rf /var/www/html/shop 2>/dev/null || true

# Clean temporary files
rm -f /tmp/exfil_*.txt /tmp/full_dump.txt 2>/dev/null || true

log "Scenario 4 teardown complete"
exit 0
