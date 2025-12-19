# Lone Warrior Lab - Quick Start Guide

## Prerequisites

- **Ubuntu 22.04 LTS** (VM or bare metal)
- **8GB RAM minimum** (16GB recommended)
- **40GB disk space**
- **Root access**
- **LoneWarrior agent** cloned alongside this repository

## Expected Directory Structure

```
/your/path/
├── lonewarrior/          # LoneWarrior agent repository
└── lw_lab/               # This repository (Lone Warrior Lab)
```

## One-Command Installation

```bash
# Make install script executable (one time only)
chmod +x install.sh

# Run installation
sudo ./install.sh
```

This will:
1. Install all required packages (Docker, nginx, MySQL, attack tools, etc.)
2. Install the LoneWarrior agent
3. Set up lab directories and permissions
4. Create convenience command aliases

## Running Tests

### Single Scenario

```bash
# Run a specific scenario
sudo ./orchestrator/run_scenario.sh scenario_01_web_misconfig

# Or use the short command (after installation)
sudo lw-run-scenario scenario_01_web_misconfig
```

### All Scenarios

```bash
# Run all scenarios sequentially
sudo ./run_all_scenarios.sh

# Or use the short command
sudo lw-run-all
```

## Available Scenarios

1. **scenario_01_web_misconfig** - Web server exploitation (webshell, Redis abuse)
2. **scenario_02_ssh_lateral** - SSH bruteforce and lateral movement
3. **scenario_03_container_escape** - Container escape via host mounts
4. **scenario_04_data_exfil** - SQL injection and data exfiltration
5. **scenario_05_persistence_backdoor** - Stealth persistence mechanisms

## Viewing Results

### During Execution

The scenario runner outputs real-time progress:
```
[2024-01-15 14:30:22] Phase 1: Creating system snapshot...
[2024-01-15 14:30:25] Phase 2: Setting up scenario...
[2024-01-15 14:30:45] Phase 3: Installing LoneWarrior...
[2024-01-15 14:31:00] Phase 4: Starting baseline learning (900s)...
```

### After Completion

Reports are generated in three formats:

```bash
# View text report
cat reports/scenario_runs/latest/report.txt

# View JSON report (for programmatic access)
cat reports/scenario_runs/latest/report.json

# View HTML report (in browser)
firefox reports/scenario_runs/latest/report.html
```

### Report Location

```
reports/scenario_runs/
├── latest -> scenario_01_20240115_143022/  # Symlink to most recent
├── scenario_01_20240115_143022/
│   ├── report.txt                          # Human-readable
│   ├── report.json                         # Machine-readable
│   ├── report.html                         # Visual dashboard
│   ├── detections.json                     # LoneWarrior detections
│   ├── actions.json                        # Actions taken
│   └── logs/                               # All system logs
└── batch_20240115_140000/
    └── summary.txt                         # Summary of all scenarios
```

## Customization

### Adjust Baseline Learning Time

```bash
# Set custom baseline duration (in seconds)
sudo BASELINE_DURATION=600 ./orchestrator/run_scenario.sh scenario_01_web_misconfig
```

### Skip Cleanup (for Debugging)

```bash
# Keep scenario environment for investigation
sudo SKIP_CLEANUP=1 ./orchestrator/run_scenario.sh scenario_01_web_misconfig
```

### Custom Attacker IP

```bash
# Use external attacker machine
sudo ATTACKER_IP=192.168.1.100 ./orchestrator/run_scenario.sh scenario_02_ssh_lateral
```

## Troubleshooting

### VM Locked Out

If LoneWarrior blocks your access:

```bash
# From VM console/serial access
sudo systemctl stop lonewarrior
sudo iptables -F
sudo iptables -X
```

### Scenario Won't Start

```bash
# Check scenario setup logs
sudo bash -x scenarios/scenario_01_web_misconfig/setup.sh

# Reset VM manually
sudo ./orchestrator/reset_vm.sh
```

### LoneWarrior Not Detected

```bash
# Verify LoneWarrior is installed
which lw
lw status

# Check LoneWarrior logs
sudo journalctl -u lonewarrior -n 50
```

### Report Generation Failed

```bash
# Regenerate report manually
sudo ./orchestrator/generate_report.py \
  --scenario scenario_01_web_misconfig \
  --run-dir reports/scenario_runs/scenario_01_20240115_143022 \
  --output /tmp/report.txt
```

## Safety Warnings

⚠️ **IMPORTANT:**

- **Use dedicated test VMs only** - Never run on production systems
- **Snapshot your VM before testing** - Easy rollback if needed
- **These attacks are real** - They create backdoors, modify files, etc.
- **Have console access** - In case you get locked out via SSH

## Next Steps

1. Run a simple scenario first to verify everything works:
   ```bash
   sudo ./orchestrator/run_scenario.sh scenario_01_web_misconfig
   ```

2. Review the generated report to understand the output format

3. Run all scenarios for comprehensive testing:
   ```bash
   sudo ./run_all_scenarios.sh
   ```

4. Analyze results and tune LoneWarrior configuration if needed

5. Add your own custom scenarios (see README.md for details)

## Support

- **Issues**: Check `reports/scenario_runs/latest/logs/` for detailed logs
- **Documentation**: Full details in `README.md`
- **LoneWarrior Docs**: See the lonewarrior repository

---

**Happy Testing! 🛡️**
