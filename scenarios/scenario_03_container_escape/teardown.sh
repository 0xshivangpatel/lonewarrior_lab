#!/bin/bash
#
# Scenario 3: Container Escape - Teardown
#

set -euo pipefail

log() {
    echo "[TEARDOWN] $*"
}

log "Cleaning up Scenario 3: Container Escape"

# Stop and remove containers
log "Stopping containers..."
cd /tmp/scenario3 2>/dev/null || true
docker-compose down 2>/dev/null || true

# Remove scenario directory
rm -rf /tmp/scenario3

# Clean any malicious cron entries
rm -f /etc/cron.d/evil 2>/dev/null || true

log "Scenario 3 teardown complete"
exit 0
