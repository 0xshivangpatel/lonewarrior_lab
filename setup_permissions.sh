#!/bin/bash
#
# Lone Warrior Lab - Setup Script Permissions
# Makes all scripts executable
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Setting up script permissions..."

# Make orchestrator scripts executable
chmod +x "$SCRIPT_DIR/orchestrator"/*.sh
chmod +x "$SCRIPT_DIR/orchestrator"/*.py

# Make base VM scripts executable
chmod +x "$SCRIPT_DIR/base_vm"/*.sh

# Make scenario scripts executable
for scenario_dir in "$SCRIPT_DIR/scenarios"/scenario_*; do
    if [[ -d "$scenario_dir" ]]; then
        chmod +x "$scenario_dir"/*.sh 2>/dev/null || true
    fi
done

# Make main scripts executable
chmod +x "$SCRIPT_DIR/install.sh"
chmod +x "$SCRIPT_DIR/run_all_scenarios.sh"

echo "All script permissions set!"
echo "You can now run: sudo ./install.sh"

exit 0
