#!/bin/bash
#
# Lone Warrior Lab - One-Command Installation
# Sets up complete testing environment
#

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

# Check OS
if ! grep -q "Ubuntu" /etc/os-release; then
    log_warning "This script is designed for Ubuntu 22.04 LTS"
    log_warning "Other distributions may work but are not tested"
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

log "=========================================="
log "Lone Warrior Lab - Installation"
log "=========================================="
log "Installation directory: $SCRIPT_DIR"
log ""

# Step 1: Install baseline packages
log "Step 1/5: Installing baseline packages..."
bash "$SCRIPT_DIR/base_vm/baseline_packages.sh" || {
    log_error "Failed to install baseline packages"
    exit 1
}
log_success "Baseline packages installed"

# Step 2: Install LoneWarrior agent
log "Step 2/5: Installing LoneWarrior agent..."

LONEWARRIOR_DIR="$(dirname "$SCRIPT_DIR")/lonewarrior"

if [[ ! -d "$LONEWARRIOR_DIR" ]]; then
    log_error "LoneWarrior directory not found at: $LONEWARRIOR_DIR"
    log "Please ensure the lonewarrior repository is cloned alongside lw_lab"
    log "Expected structure:"
    log "  /path/to/lonewarrior/"
    log "  /path/to/lw_lab/"
    exit 1
fi

if ! command -v lw &> /dev/null; then
    log "Installing LoneWarrior from $LONEWARRIOR_DIR..."
    cd "$LONEWARRIOR_DIR"
    bash install.sh || {
        log_error "Failed to install LoneWarrior"
        exit 1
    }
else
    log "LoneWarrior already installed"
fi

log_success "LoneWarrior agent installed"

# Step 3: Set up lab directories
log "Step 3/5: Setting up lab directories..."

mkdir -p /var/log/lonewarrior-lab
mkdir -p /var/lib/lonewarrior-lab
mkdir -p "$SCRIPT_DIR/reports/scenario_runs"

chmod 755 /var/log/lonewarrior-lab
chmod 755 /var/lib/lonewarrior-lab

log_success "Lab directories created"

# Step 4: Make scripts executable
log "Step 4/5: Setting script permissions..."

chmod +x "$SCRIPT_DIR/orchestrator/"*.sh
chmod +x "$SCRIPT_DIR/orchestrator/"*.py
chmod +x "$SCRIPT_DIR/base_vm/"*.sh

for scenario_dir in "$SCRIPT_DIR/scenarios"/scenario_*; do
    if [[ -d "$scenario_dir" ]]; then
        chmod +x "$scenario_dir"/*.sh 2>/dev/null || true
    fi
done

log_success "Script permissions set"

# Step 5: Create symlinks for easy access
log "Step 5/5: Creating convenience symlinks..."

ln -sf "$SCRIPT_DIR/orchestrator/run_scenario.sh" /usr/local/bin/lw-run-scenario 2>/dev/null || true
ln -sf "$SCRIPT_DIR/run_all_scenarios.sh" /usr/local/bin/lw-run-all 2>/dev/null || true

log_success "Symlinks created"

# Display success message
log ""
log "=========================================="
log_success "Installation Complete!"
log "=========================================="
log ""
log "Lone Warrior Lab is now installed and ready to use."
log ""
log "Quick Start:"
log "  • Run single scenario:"
log "    sudo $SCRIPT_DIR/orchestrator/run_scenario.sh scenario_01_web_misconfig"
log "    OR: sudo lw-run-scenario scenario_01_web_misconfig"
log ""
log "  • Run all scenarios:"
log "    sudo $SCRIPT_DIR/run_all_scenarios.sh"
log "    OR: sudo lw-run-all"
log ""
log "  • View available scenarios:"
log "    ls $SCRIPT_DIR/scenarios/"
log ""
log "Reports will be saved to:"
log "  $SCRIPT_DIR/reports/scenario_runs/"
log ""
log "Documentation:"
log "  $SCRIPT_DIR/README.md"
log ""
log "=========================================="

exit 0
