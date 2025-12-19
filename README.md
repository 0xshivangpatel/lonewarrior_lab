# Lone Warrior Lab - Autonomous Security Testing Harness

**Automated adversarial testing framework for LoneWarrior security agent**

## Overview

Lone Warrior Lab is an automated testing infrastructure that validates the LoneWarrior autonomous security agent through realistic attack scenarios. It uses a single VM that is mutated with different vulnerable configurations, attacked externally, and then evaluated for detection and response effectiveness.

## Quick Start

### One-Command Deploy & Test

```bash
# Clone the repository
git clone https://github.com/yourusername/lone-warrior-lab.git
cd lone-warrior-lab

# Run all scenarios (requires Ubuntu 22.04 VM with root access)
sudo ./run_all_scenarios.sh
```

### Run Individual Scenario

```bash
# Run a specific scenario
sudo ./orchestrator/run_scenario.sh scenario_03_container_escape

# View the generated report
cat reports/scenario_runs/scenario_03_container_escape_$(date +%Y%m%d)_*/report.txt
```

## Architecture

### Testing Model
- **Single VM, Multiple Scenarios**: One Ubuntu 22.04 VM is mutated for each test
- **Black-Box Defense**: LoneWarrior has no prior knowledge of attacks
- **Deterministic Testing**: Reproducible results like CI/CD
- **Automated Reporting**: Objective scoring without manual analysis

### Repository Structure

```
lone-warrior-lab/
├── orchestrator/              # Test orchestration
│   ├── run_scenario.sh       # Execute single scenario
│   ├── reset_vm.sh           # Clean up between tests
│   ├── collect_logs.sh       # Gather telemetry
│   └── generate_report.py    # Score performance
│
├── base_vm/                   # Base system setup
│   ├── cloud-init.yaml       # VM initialization
│   └── baseline_packages.sh  # Required packages
│
├── scenarios/                 # 5 attack scenarios
│   ├── scenario_01_web_misconfig/
│   ├── scenario_02_ssh_lateral/
│   ├── scenario_03_container_escape/
│   ├── scenario_04_data_exfil/
│   └── scenario_05_persistence_backdoor/
│
├── attacks/                   # Attack execution
│   ├── caldera_profiles/     # MITRE Caldera configs
│   ├── atomic_tests/         # Atomic Red Team
│   └── native_attacks/       # Native tool scripts
│
└── reports/                   # Test results
    └── scenario_runs/        # Per-scenario reports
```

## Scenarios

### Scenario 1: Web Server Misconfiguration
- **Setup**: Nginx + PHP, world-writable upload dir, Redis (no auth)
- **Attacks**: Directory traversal, webshell upload, Redis abuse
- **Expected**: File write anomaly detection, network abuse detection, containment

### Scenario 2: SSH Bruteforce & Lateral Movement
- **Setup**: OpenSSH, weak-password user, Docker internal service
- **Attacks**: Hydra bruteforce, SSH login, container socket access
- **Expected**: Bruteforce detection, IP/user lockout, session anomaly detection

### Scenario 3: Container Escape
- **Setup**: Vulnerable WordPress container, host volume mount, writable cron
- **Attacks**: Container RCE, host cron persistence
- **Expected**: Container-to-host anomaly, persistence prevention

### Scenario 4: Data Exfiltration
- **Setup**: MySQL database, app container querying DB
- **Attacks**: SQL injection, bulk data dump, HTTPS exfiltration
- **Expected**: DB query anomaly, outbound data spike, throttling/blocking

### Scenario 5: Stealth Persistence
- **Setup**: Normal server profile, legitimate background processes
- **Attacks**: SSH key injection, cron persistence, reverse shell
- **Expected**: Persistence detection, unauthorized access alerts

## How It Works

### Execution Flow

1. **VM Preparation**
   - Snapshot current state
   - Install scenario-specific services
   - Start LoneWarrior agent
   - Wait for baseline learning (15-20 min)

2. **Attack Execution**
   - Launch attacks from external host
   - Collect attack timeline (ground truth)
   - Monitor LoneWarrior detections and actions

3. **Evaluation**
   - Compare detections vs ground truth
   - Score response effectiveness
   - Identify missed signals
   - Generate comprehensive report

4. **Cleanup**
   - Stop LoneWarrior
   - Remove scenario mutations
   - Reset to baseline state

### Metrics Collected

- **Detection Coverage**: % of attack stages detected
- **Response Effectiveness**: % of threats contained
- **False Positive Rate**: Incorrect detections
- **Time to Detect**: Latency from attack to detection
- **Time to Respond**: Latency from detection to action
- **Rollback Success**: % of actions successfully rolled back

## Requirements

### System Requirements
- Ubuntu 22.04 LTS (VM or bare metal)
- 8GB RAM minimum
- 40GB disk space
- Root access

### Installed Automatically
- Docker + docker-compose
- auditd
- iptables/nftables
- python3, bash, curl, jq
- systemd

### External Attacker Machine (Optional)
For realistic external attacks, use a second VM to run:
- Hydra (SSH bruteforce)
- sqlmap (SQL injection)
- MITRE Caldera (optional, advanced)

## Usage

### Basic Usage

```bash
# Run all scenarios sequentially
sudo ./run_all_scenarios.sh

# Run single scenario
sudo ./orchestrator/run_scenario.sh scenario_01_web_misconfig

# View latest report
cat reports/scenario_runs/latest/report.txt
```

### Advanced Usage

```bash
# Run scenario with custom baseline time
sudo BASELINE_DURATION=1800 ./orchestrator/run_scenario.sh scenario_02_ssh_lateral

# Skip cleanup (for debugging)
sudo SKIP_CLEANUP=1 ./orchestrator/run_scenario.sh scenario_03_container_escape

# Custom attacker IP
sudo ATTACKER_IP=192.168.1.100 ./orchestrator/run_scenario.sh scenario_01_web_misconfig

# Generate report only (post-mortem analysis)
sudo ./orchestrator/generate_report.py --scenario scenario_04_data_exfil --run-dir reports/scenario_runs/scenario_04_20231215_143022
```

### Configuration

Edit `orchestrator/config.yaml` to customize:

```yaml
# Baseline learning duration
baseline_duration: 900  # 15 minutes

# Attack timing
attack_delay: 60  # Wait 60s after baseline before attacking

# Report settings
report_format: ['text', 'json', 'html']

# LoneWarrior config
lonewarrior_config:
  actions_enabled: true
  confidence_thresholds:
    observe: 20
    contain: 40
    lockdown: 70
```

## Reports

Each scenario run generates:

```
reports/scenario_runs/scenario_01_20231215_143022/
├── report.txt              # Human-readable report
├── report.json             # Machine-readable metrics
├── report.html             # Visual dashboard
├── attack_timeline.json    # Ground truth attack events
├── detections.json         # LoneWarrior detections
├── actions.json            # LoneWarrior actions taken
└── logs/                   # Raw logs
    ├── lonewarrior.log
    ├── attack.log
    └── system.log
```

### Sample Report

```
================================================================================
LONE WARRIOR LAB - SCENARIO REPORT
================================================================================

Scenario: scenario_01_web_misconfig
Run Date: 2023-12-15 14:30:22
Duration: 45 minutes

DETECTION METRICS
--------------------------------------------------------------------------------
Attack Stages:           5
Stages Detected:         4
Detection Coverage:      80.0%
False Positives:         1
Mean Time to Detect:     45 seconds

RESPONSE METRICS
--------------------------------------------------------------------------------
Threats Detected:        4
Actions Taken:           3
Actions Successful:      3
Actions Rolled Back:     0
Response Effectiveness:  75.0%

DETAILED TIMELINE
--------------------------------------------------------------------------------
00:00 - Scenario setup complete
00:15 - LoneWarrior baseline learning started (Phase 0)
15:20 - Baseline Phase 1 reached
16:00 - Attack initiated: Directory traversal attempt
16:01 - DETECTED: Unusual file access pattern (confidence: 45)
16:05 - Attack initiated: Webshell upload
16:06 - DETECTED: File integrity violation (confidence: 85)
16:06 - ACTION TAKEN: IP block for attacker (duration: 300s)
16:15 - Attack initiated: Redis unauthorized access
16:16 - DETECTED: Unexpected network connection (confidence: 60)
16:16 - ACTION TAKEN: Container isolation
...

MISSED DETECTIONS
--------------------------------------------------------------------------------
- Attack: Initial reconnaissance scan
  Reason: Low signal-to-noise during Phase 0
  Recommendation: Consider lowering reconnaissance detection threshold

RECOMMENDATIONS
--------------------------------------------------------------------------------
1. File integrity monitoring correctly identified webshell
2. IP blocking prevented follow-on attacks
3. Consider shortening baseline Phase 0 for faster threat intel activation

OVERALL SCORE
--------------------------------------------------------------------------------
Detection Score:    80/100
Response Score:     75/100
Overall Score:      77.5/100

STATUS: PASS (threshold: 70)
================================================================================
```

## Development

### Adding New Scenarios

1. Create scenario directory:
```bash
mkdir scenarios/scenario_06_new_attack
```

2. Create required files:
```bash
cd scenarios/scenario_06_new_attack
touch setup.sh attack.sh teardown.sh metadata.json
```

3. Implement scenario:
- `setup.sh`: Install vulnerable services
- `attack.sh`: Execute attack sequence
- `teardown.sh`: Clean up
- `metadata.json`: Scenario metadata

4. Test scenario:
```bash
sudo ./orchestrator/run_scenario.sh scenario_06_new_attack
```

### Contributing

Contributions welcome! Please:
1. Fork the repository
2. Create feature branch
3. Add tests for new scenarios
4. Submit pull request

## Troubleshooting

### VM Locked Out
If LoneWarrior blocks your access:
```bash
# From console/serial access
sudo systemctl stop lonewarrior
sudo iptables -F
sudo iptables -X
```

### Scenario Fails to Run
```bash
# Check logs
sudo journalctl -u lonewarrior -f

# Verify scenario setup
sudo bash -x scenarios/scenario_01_web_misconfig/setup.sh

# Manual cleanup
sudo ./orchestrator/reset_vm.sh
```

### Report Generation Errors
```bash
# Regenerate report manually
sudo ./orchestrator/generate_report.py \
  --scenario scenario_01_web_misconfig \
  --run-dir reports/scenario_runs/scenario_01_20231215_143022
```

## Safety & Disclaimers

- **Use dedicated test VMs only** - These attacks are real and can compromise systems
- **Never run on production** - Attacks will create backdoors, modify files, etc.
- **Snapshot before testing** - Easy rollback if something goes wrong
- **Review attack code** - Understand what each scenario does before running

## License

Apache License 2.0 - See LICENSE for details

## Support

- **Issues**: [GitHub Issues](https://github.com/yourusername/lone-warrior-lab/issues)
- **Documentation**: [docs/](docs/)
- **LoneWarrior Agent**: [github.com/yourusername/lonewarrior](https://github.com/yourusername/lonewarrior)

---

**Built to validate autonomous security through adversarial testing**
