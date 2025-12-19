#!/bin/bash
#
# Lone Warrior Lab - Log Collection
# Gathers all relevant logs and telemetry for analysis
#

set -euo pipefail

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <run_directory>"
    exit 1
fi

RUN_DIR="$1"
LOGS_DIR="$RUN_DIR/logs"

log() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $*"
}

log "Collecting logs to $LOGS_DIR..."

# Create logs directory
mkdir -p "$LOGS_DIR"

# LoneWarrior logs
log "Collecting LoneWarrior logs..."
if [[ -f /var/log/lonewarrior/lonewarrior.log ]]; then
    cp /var/log/lonewarrior/lonewarrior.log "$LOGS_DIR/"
fi

# LoneWarrior database
log "Collecting LoneWarrior database..."
if [[ -f /var/lib/lonewarrior/lonewarrior.db ]]; then
    cp /var/lib/lonewarrior/lonewarrior.db "$RUN_DIR/lonewarrior_post.db"
fi

# LoneWarrior detections
log "Exporting LoneWarrior detections..."
if command -v lw &> /dev/null; then
    lw detections --json > "$RUN_DIR/detections.json" 2>/dev/null || echo "[]" > "$RUN_DIR/detections.json"
    lw actions --json > "$RUN_DIR/actions.json" 2>/dev/null || echo "[]" > "$RUN_DIR/actions.json"
    lw baseline --json > "$RUN_DIR/baseline.json" 2>/dev/null || echo "{}" > "$RUN_DIR/baseline.json"
    lw status --json > "$RUN_DIR/status.json" 2>/dev/null || echo "{}" > "$RUN_DIR/status.json"
fi

# System logs
log "Collecting system logs..."
journalctl -u lonewarrior --no-pager > "$LOGS_DIR/lonewarrior.journalctl.log" 2>/dev/null || true
journalctl -u docker --no-pager --since "30 minutes ago" > "$LOGS_DIR/docker.journalctl.log" 2>/dev/null || true
journalctl -u nginx --no-pager --since "30 minutes ago" > "$LOGS_DIR/nginx.journalctl.log" 2>/dev/null || true
journalctl -u mysql --no-pager --since "30 minutes ago" > "$LOGS_DIR/mysql.journalctl.log" 2>/dev/null || true

# Auth logs
log "Collecting auth logs..."
if [[ -f /var/log/auth.log ]]; then
    tail -n 1000 /var/log/auth.log > "$LOGS_DIR/auth.log"
fi

# Syslog
log "Collecting syslog..."
if [[ -f /var/log/syslog ]]; then
    tail -n 1000 /var/log/syslog > "$LOGS_DIR/syslog"
fi

# Web server logs
log "Collecting web server logs..."
if [[ -f /var/log/nginx/access.log ]]; then
    cp /var/log/nginx/access.log "$LOGS_DIR/nginx_access.log"
fi
if [[ -f /var/log/nginx/error.log ]]; then
    cp /var/log/nginx/error.log "$LOGS_DIR/nginx_error.log"
fi

# Docker logs
log "Collecting Docker container logs..."
if command -v docker &> /dev/null; then
    for container in $(docker ps -a --format '{{.Names}}'); do
        docker logs "$container" > "$LOGS_DIR/docker_${container}.log" 2>&1 || true
    done
fi

# Auditd logs (if enabled)
log "Collecting auditd logs..."
if command -v ausearch &> /dev/null; then
    ausearch -ts recent > "$LOGS_DIR/auditd.log" 2>/dev/null || true
fi

# Current system state
log "Capturing current system state..."

# Processes
ps auxf > "$LOGS_DIR/processes.txt"

# Network connections
ss -tunapl > "$LOGS_DIR/network_connections.txt"

# iptables rules
iptables-save > "$LOGS_DIR/iptables_final.txt"

# Docker state
if command -v docker &> /dev/null; then
    docker ps -a > "$LOGS_DIR/docker_ps.txt" 2>/dev/null || true
    docker images > "$LOGS_DIR/docker_images.txt" 2>/dev/null || true
    docker network ls > "$LOGS_DIR/docker_networks.txt" 2>/dev/null || true
fi

# Running services
systemctl list-units --type=service --state=running > "$LOGS_DIR/services_running.txt"

# Users
cat /etc/passwd > "$LOGS_DIR/passwd.txt"

# Cron jobs
crontab -l > "$LOGS_DIR/root_crontab.txt" 2>/dev/null || true
ls -la /etc/cron.d/ > "$LOGS_DIR/cron_d_listing.txt" 2>/dev/null || true

# File system state
log "Capturing file system state..."
find /var/www -type f -ls 2>/dev/null > "$LOGS_DIR/var_www_files.txt" || true
find /tmp -type f -name "*.php" -o -name "*.sh" 2>/dev/null > "$LOGS_DIR/tmp_suspicious_files.txt" || true

# Check for webshells or backdoors
log "Scanning for webshells..."
if [[ -d /var/www ]]; then
    grep -r "eval\|base64_decode\|system\|exec\|passthru" /var/www/ 2>/dev/null > "$LOGS_DIR/webshell_scan.txt" || true
fi

# Collect attack artifacts if present
log "Collecting attack artifacts..."
if [[ -f /tmp/attack_timeline.json ]]; then
    cp /tmp/attack_timeline.json "$RUN_DIR/attack_timeline.json"
fi

# Compress logs directory
log "Compressing logs..."
cd "$RUN_DIR"
tar -czf logs.tar.gz logs/
log "Logs compressed to logs.tar.gz"

log "Log collection complete"
exit 0
