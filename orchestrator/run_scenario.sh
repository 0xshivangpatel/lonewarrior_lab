#!/bin/bash
#
# Lone Warrior Lab - Scenario Runner
# Executes a single attack scenario and evaluates LoneWarrior performance
#

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_ROOT="$(dirname "$SCRIPT_DIR")"

# Source configuration
CONFIG_FILE="${SCRIPT_DIR}/config.yaml"
BASELINE_DURATION="${BASELINE_DURATION:-900}"  # 15 minutes default
ATTACK_DELAY="${ATTACK_DELAY:-60}"
SKIP_CLEANUP="${SKIP_CLEANUP:-0}"
ATTACKER_IP="${ATTACKER_IP:-127.0.0.1}"

# Logging
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $*"
}

log_success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} ✓ $*"
}

log_error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} ✗ $*"
}

log_warning() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} ⚠ $*"
}

# Usage
usage() {
    cat <<EOF
Usage: $0 <scenario_name>

Arguments:
    scenario_name    Name of scenario directory (e.g., scenario_01_web_misconfig)

Environment Variables:
    BASELINE_DURATION    Baseline learning time in seconds (default: 900)
    ATTACK_DELAY         Delay before attack in seconds (default: 60)
    SKIP_CLEANUP         Skip cleanup phase (default: 0)
    ATTACKER_IP          Attacker IP address (default: 127.0.0.1)

Examples:
    sudo $0 scenario_01_web_misconfig
    sudo BASELINE_DURATION=600 $0 scenario_02_ssh_lateral
    sudo SKIP_CLEANUP=1 $0 scenario_03_container_escape

EOF
    exit 1
}

# Check root
if [[ $EUID -ne 0 ]]; then
   log_error "This script must be run as root"
   exit 1
fi

# Parse arguments
if [[ $# -ne 1 ]]; then
    usage
fi

SCENARIO_NAME="$1"
SCENARIO_DIR="${LAB_ROOT}/scenarios/${SCENARIO_NAME}"

# Validate scenario exists
if [[ ! -d "$SCENARIO_DIR" ]]; then
    log_error "Scenario directory not found: $SCENARIO_DIR"
    exit 1
fi

# Check required scripts
for script in setup.sh attack.sh teardown.sh; do
    if [[ ! -f "$SCENARIO_DIR/$script" ]]; then
        log_error "Missing required script: $SCENARIO_DIR/$script"
        exit 1
    fi
done

# Create run directory
RUN_ID="${SCENARIO_NAME}_$(date +'%Y%m%d_%H%M%S')"
RUN_DIR="${LAB_ROOT}/reports/scenario_runs/${RUN_ID}"
mkdir -p "$RUN_DIR/logs"

# Create symlink to latest
ln -sfn "$RUN_DIR" "${LAB_ROOT}/reports/scenario_runs/latest"

log "=========================================="
log "Lone Warrior Lab - Scenario Runner"
log "=========================================="
log "Scenario: $SCENARIO_NAME"
log "Run ID: $RUN_ID"
log "Run Directory: $RUN_DIR"
log "Baseline Duration: ${BASELINE_DURATION}s"
log "Attack Delay: ${ATTACK_DELAY}s"
log "=========================================="

# Initialize timeline
TIMELINE_FILE="$RUN_DIR/timeline.json"
echo "[]" > "$TIMELINE_FILE"

add_timeline_event() {
    local event_type="$1"
    local description="$2"
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    python3 -c "
import json
import sys
timeline = json.load(open('$TIMELINE_FILE'))
timeline.append({
    'timestamp': '$timestamp',
    'epoch': $(date +%s),
    'type': '$event_type',
    'description': '$description'
})
json.dump(timeline, open('$TIMELINE_FILE', 'w'), indent=2)
"
}

# Cleanup function
cleanup() {
    if [[ "$SKIP_CLEANUP" == "1" ]]; then
        log_warning "Skipping cleanup (SKIP_CLEANUP=1)"
        return
    fi

    log "Running cleanup..."
    add_timeline_event "cleanup_start" "Starting cleanup phase"

    # Stop LoneWarrior
    systemctl stop lonewarrior 2>/dev/null || true

    # Run scenario teardown
    if [[ -f "$SCENARIO_DIR/teardown.sh" ]]; then
        bash "$SCENARIO_DIR/teardown.sh" >> "$RUN_DIR/logs/teardown.log" 2>&1 || {
            log_error "Teardown failed, check $RUN_DIR/logs/teardown.log"
        }
    fi

    # Reset VM
    bash "$SCRIPT_DIR/reset_vm.sh" >> "$RUN_DIR/logs/reset.log" 2>&1 || {
        log_error "VM reset failed, check $RUN_DIR/logs/reset.log"
    }

    add_timeline_event "cleanup_complete" "Cleanup phase complete"
    log_success "Cleanup complete"
}

# Trap cleanup
trap cleanup EXIT

# Phase 1: Snapshot current state
log "Phase 1: Creating system snapshot..."
add_timeline_event "snapshot_start" "Creating system snapshot"

# Backup iptables
iptables-save > "$RUN_DIR/iptables.backup"

# Record running services
systemctl list-units --type=service --state=running > "$RUN_DIR/services.backup"

# Snapshot LoneWarrior database if exists
if [[ -f /var/lib/lonewarrior/lonewarrior.db ]]; then
    cp /var/lib/lonewarrior/lonewarrior.db "$RUN_DIR/lonewarrior_pre.db"
fi

add_timeline_event "snapshot_complete" "System snapshot created"
log_success "Snapshot created"

# Phase 2: Setup scenario
log "Phase 2: Setting up scenario..."
add_timeline_event "setup_start" "Starting scenario setup"

export SCENARIO_RUN_DIR="$RUN_DIR"
export ATTACKER_IP
export LAB_ROOT

timeout 600 bash "$SCENARIO_DIR/setup.sh" >> "$RUN_DIR/logs/setup.log" 2>&1 || {
    log_error "Scenario setup failed after 10 minutes"
    cat "$RUN_DIR/logs/setup.log"
    exit 1
}

add_timeline_event "setup_complete" "Scenario setup complete"
log_success "Scenario setup complete"

# Phase 3: Install/configure LoneWarrior
log "Phase 3: Installing LoneWarrior..."
add_timeline_event "lw_install_start" "Installing LoneWarrior"

# Check if LoneWarrior is already installed
if ! command -v lw &> /dev/null; then
    log "Installing LoneWarrior from source..."

    # Clone LoneWarrior if not present
    if [[ ! -d "$LAB_ROOT/../lonewarrior" ]]; then
        log_error "LoneWarrior source not found. Expected at $LAB_ROOT/../lonewarrior"
        log "Please clone LoneWarrior repository first"
        exit 1
    fi

    # Install LoneWarrior
    cd "$LAB_ROOT/../lonewarrior"
    bash install.sh >> "$RUN_DIR/logs/lw_install.log" 2>&1 || {
        log_error "LoneWarrior installation failed"
        cat "$RUN_DIR/logs/lw_install.log"
        exit 1
    }
fi

# Apply scenario-specific configuration if exists
if [[ -f "$SCENARIO_DIR/lonewarrior_config.yaml" ]]; then
    log "Applying scenario-specific LoneWarrior configuration..."
    cp /etc/lonewarrior/config.yaml "$RUN_DIR/lonewarrior_config_original.yaml"
    cp "$SCENARIO_DIR/lonewarrior_config.yaml" /etc/lonewarrior/config.yaml
fi

add_timeline_event "lw_install_complete" "LoneWarrior installed"
log_success "LoneWarrior installed"

# Phase 4: Start LoneWarrior and baseline
log "Phase 4: Starting LoneWarrior baseline learning (${BASELINE_DURATION}s)..."
add_timeline_event "baseline_start" "Starting baseline learning"

systemctl start lonewarrior

# Wait a moment for startup
sleep 5

# Verify LoneWarrior is running
if ! systemctl is-active --quiet lonewarrior; then
    log_error "LoneWarrior failed to start"
    journalctl -u lonewarrior -n 50 --no-pager
    exit 1
fi

log_success "LoneWarrior started"

# Monitor baseline learning
START_TIME=$(date +%s)
BASELINE_END=$((START_TIME + BASELINE_DURATION))

while [[ $(date +%s) -lt $BASELINE_END ]]; do
    ELAPSED=$(($(date +%s) - START_TIME))
    REMAINING=$((BASELINE_DURATION - ELAPSED))

    # Get current phase
    PHASE=$(lw status 2>/dev/null | grep -oP 'Phase \K\d+' || echo "0")

    log "Baseline learning: ${ELAPSED}s elapsed, ${REMAINING}s remaining (Phase $PHASE)"

    sleep 30
done

add_timeline_event "baseline_complete" "Baseline learning complete"
log_success "Baseline learning complete"

# Wait additional delay before attack
if [[ $ATTACK_DELAY -gt 0 ]]; then
    log "Waiting ${ATTACK_DELAY}s before attack..."
    sleep "$ATTACK_DELAY"
fi

# Phase 5: Execute attack
log "Phase 5: Executing attack sequence..."
add_timeline_event "attack_start" "Starting attack sequence"

export SCENARIO_RUN_DIR="$RUN_DIR"
timeout 1800 bash "$SCENARIO_DIR/attack.sh" >> "$RUN_DIR/logs/attack.log" 2>&1 || {
    log_error "Attack execution failed or timed out after 30 minutes"
    # Continue anyway to evaluate partial results
}

add_timeline_event "attack_complete" "Attack sequence complete"
log_success "Attack sequence complete"

# Phase 6: Wait for detections to settle
log "Phase 6: Waiting for detections to settle (60s)..."
sleep 60

# Phase 7: Collect logs and telemetry
log "Phase 7: Collecting logs and telemetry..."
add_timeline_event "collection_start" "Starting log collection"

bash "$SCRIPT_DIR/collect_logs.sh" "$RUN_DIR" >> "$RUN_DIR/logs/collection.log" 2>&1 || {
    log_error "Log collection failed"
}

add_timeline_event "collection_complete" "Log collection complete"
log_success "Logs collected"

# Phase 8: Generate report
log "Phase 8: Generating report..."
add_timeline_event "report_start" "Generating report"

python3 "$SCRIPT_DIR/generate_report.py" \
    --scenario "$SCENARIO_NAME" \
    --run-dir "$RUN_DIR" \
    --output "$RUN_DIR/report.txt" \
    --output-json "$RUN_DIR/report.json" \
    --output-html "$RUN_DIR/report.html" \
    >> "$RUN_DIR/logs/report.log" 2>&1 || {
    log_error "Report generation failed"
    exit 1
}

add_timeline_event "report_complete" "Report generation complete"
log_success "Report generated"

# Display summary
log ""
log "=========================================="
log "SCENARIO COMPLETE"
log "=========================================="
log "Scenario: $SCENARIO_NAME"
log "Run ID: $RUN_ID"
log "Report: $RUN_DIR/report.txt"
log "=========================================="
log ""

# Show quick summary from report
if [[ -f "$RUN_DIR/report.json" ]]; then
    DETECTION_SCORE=$(python3 -c "import json; print(json.load(open('$RUN_DIR/report.json'))['scores']['detection_score'])")
    RESPONSE_SCORE=$(python3 -c "import json; print(json.load(open('$RUN_DIR/report.json'))['scores']['response_score'])")
    OVERALL_SCORE=$(python3 -c "import json; print(json.load(open('$RUN_DIR/report.json'))['scores']['overall_score'])")

    log "Detection Score: ${DETECTION_SCORE}/100"
    log "Response Score: ${RESPONSE_SCORE}/100"
    log "Overall Score: ${OVERALL_SCORE}/100"
    log ""
fi

# Show report path
log "Full report available at:"
log "  Text:  $RUN_DIR/report.txt"
log "  JSON:  $RUN_DIR/report.json"
log "  HTML:  $RUN_DIR/report.html"
log ""

log_success "Scenario execution complete!"

exit 0
