#!/bin/bash
#
# Lone Warrior Lab - Run All Scenarios
# Executes all scenarios sequentially and generates summary report
#

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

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

# Check root
if [[ $EUID -ne 0 ]]; then
   log_error "This script must be run as root"
   exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ORCHESTRATOR_DIR="$SCRIPT_DIR/orchestrator"
SCENARIOS_DIR="$SCRIPT_DIR/scenarios"
REPORTS_DIR="$SCRIPT_DIR/reports/scenario_runs"

# Create batch run directory
BATCH_RUN_ID="batch_$(date +'%Y%m%d_%H%M%S')"
BATCH_RUN_DIR="$REPORTS_DIR/$BATCH_RUN_ID"
mkdir -p "$BATCH_RUN_DIR"

log "=========================================="
log "Lone Warrior Lab - Full Test Suite"
log "=========================================="
log "Batch Run ID: $BATCH_RUN_ID"
log "Batch Directory: $BATCH_RUN_DIR"
log "=========================================="
log ""

# Find all scenarios
SCENARIOS=($(ls -1d "$SCENARIOS_DIR"/scenario_* 2>/dev/null | xargs -n1 basename | sort))

if [[ ${#SCENARIOS[@]} -eq 0 ]]; then
    log_error "No scenarios found in $SCENARIOS_DIR"
    exit 1
fi

log "Found ${#SCENARIOS[@]} scenarios:"
for scenario in "${SCENARIOS[@]}"; do
    log "  - $scenario"
done
log ""

# Initialize results
declare -A RESULTS
TOTAL_SCENARIOS=${#SCENARIOS[@]}
PASSED=0
FAILED=0

# Run each scenario
for i in "${!SCENARIOS[@]}"; do
    scenario="${SCENARIOS[$i]}"
    scenario_num=$((i + 1))

    log ""
    log "=========================================="
    log "Running Scenario $scenario_num/$TOTAL_SCENARIOS: $scenario"
    log "=========================================="
    log ""

    # Run scenario
    if bash "$ORCHESTRATOR_DIR/run_scenario.sh" "$scenario"; then
        RESULTS["$scenario"]="PASS"
        ((PASSED++))
        log_success "Scenario $scenario completed successfully"
    else
        RESULTS["$scenario"]="FAIL"
        ((FAILED++))
        log_error "Scenario $scenario failed"
    fi

    # Wait between scenarios
    if [[ $scenario_num -lt $TOTAL_SCENARIOS ]]; then
        log ""
        log "Waiting 30 seconds before next scenario..."
        sleep 30
    fi
done

# Generate summary report
log ""
log "=========================================="
log "Generating Summary Report"
log "=========================================="

SUMMARY_FILE="$BATCH_RUN_DIR/summary.txt"
SUMMARY_JSON="$BATCH_RUN_DIR/summary.json"

# Text summary
cat > "$SUMMARY_FILE" <<EOF
================================================================================
LONE WARRIOR LAB - BATCH RUN SUMMARY
================================================================================

Batch Run ID: $BATCH_RUN_ID
Date: $(date +'%Y-%m-%d %H:%M:%S')
Total Scenarios: $TOTAL_SCENARIOS
Passed: $PASSED
Failed: $FAILED
Success Rate: $(awk "BEGIN {printf \"%.1f\", ($PASSED/$TOTAL_SCENARIOS)*100}")%

================================================================================
SCENARIO RESULTS
================================================================================

EOF

# Add individual results
for scenario in "${SCENARIOS[@]}"; do
    result="${RESULTS[$scenario]}"
    printf "%-50s %s\n" "$scenario" "$result" >> "$SUMMARY_FILE"

    # Try to get scores from individual report
    LATEST_REPORT=$(find "$REPORTS_DIR" -name "${scenario}_*" -type d 2>/dev/null | sort -r | head -1)
    if [[ -n "$LATEST_REPORT" ]] && [[ -f "$LATEST_REPORT/report.json" ]]; then
        SCORE=$(python3 -c "import json; print(json.load(open('$LATEST_REPORT/report.json'))['scores']['overall_score'])" 2>/dev/null || echo "N/A")
        echo "  Overall Score: $SCORE/100" >> "$SUMMARY_FILE"
    fi
done

cat >> "$SUMMARY_FILE" <<EOF

================================================================================
INDIVIDUAL REPORTS
================================================================================

EOF

for scenario in "${SCENARIOS[@]}"; do
    LATEST_REPORT=$(find "$REPORTS_DIR" -name "${scenario}_*" -type d 2>/dev/null | sort -r | head -1)
    if [[ -n "$LATEST_REPORT" ]]; then
        echo "$scenario: $LATEST_REPORT/report.txt" >> "$SUMMARY_FILE"
    fi
done

cat >> "$SUMMARY_FILE" <<EOF

================================================================================
END OF SUMMARY
================================================================================
EOF

# JSON summary
cat > "$SUMMARY_JSON" <<EOF
{
  "batch_run_id": "$BATCH_RUN_ID",
  "date": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "total_scenarios": $TOTAL_SCENARIOS,
  "passed": $PASSED,
  "failed": $FAILED,
  "success_rate": $(awk "BEGIN {printf \"%.1f\", ($PASSED/$TOTAL_SCENARIOS)*100}"),
  "results": {
EOF

first=true
for scenario in "${SCENARIOS[@]}"; do
    if [[ "$first" == "false" ]]; then
        echo "," >> "$SUMMARY_JSON"
    fi
    first=false

    result="${RESULTS[$scenario]}"
    LATEST_REPORT=$(find "$REPORTS_DIR" -name "${scenario}_*" -type d 2>/dev/null | sort -r | head -1)
    SCORE="null"
    if [[ -n "$LATEST_REPORT" ]] && [[ -f "$LATEST_REPORT/report.json" ]]; then
        SCORE=$(python3 -c "import json; print(json.load(open('$LATEST_REPORT/report.json'))['scores']['overall_score'])" 2>/dev/null || echo "null")
    fi

    cat >> "$SUMMARY_JSON" <<SCENARIO_EOF
    "$scenario": {
      "result": "$result",
      "score": $SCORE,
      "report_dir": "$LATEST_REPORT"
    }
SCENARIO_EOF
done

cat >> "$SUMMARY_JSON" <<EOF

  }
}
EOF

# Display summary
log ""
log "=========================================="
log "BATCH RUN COMPLETE"
log "=========================================="
log ""
cat "$SUMMARY_FILE"
log ""
log "=========================================="
log "Summary saved to:"
log "  Text: $SUMMARY_FILE"
log "  JSON: $SUMMARY_JSON"
log "=========================================="

# Exit with appropriate code
if [[ $FAILED -gt 0 ]]; then
    exit 1
else
    exit 0
fi
