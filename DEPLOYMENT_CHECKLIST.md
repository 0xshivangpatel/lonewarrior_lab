# Lone Warrior Lab - Deployment Checklist

## Pre-Deployment

### System Requirements
- [ ] Ubuntu 22.04 LTS (VM or bare metal)
- [ ] 8GB RAM minimum (16GB recommended)
- [ ] 40GB free disk space
- [ ] Root/sudo access
- [ ] Internet connectivity

### Repository Setup
- [ ] LoneWarrior repository cloned
- [ ] lw_lab repository cloned
- [ ] Both repositories in same parent directory
- [ ] Directory structure verified:
  ```
  /path/to/
  ├── lonewarrior/
  └── lw_lab/
  ```

### Safety Precautions
- [ ] Using dedicated test VM (NOT production)
- [ ] VM snapshot created (for easy rollback)
- [ ] Console/serial access available (not just SSH)
- [ ] Network isolated or monitored
- [ ] Backup of critical data (if any)

## Installation

### Step 1: Initial Setup
```bash
cd lw_lab
chmod +x setup_permissions.sh
./setup_permissions.sh
```
- [ ] All scripts are executable
- [ ] No permission errors

### Step 2: Run Installation
```bash
sudo ./install.sh
```
- [ ] Baseline packages installed
- [ ] Docker installed and running
- [ ] LoneWarrior agent installed
- [ ] `lw` command available
- [ ] Lab directories created
- [ ] No installation errors

### Step 3: Verify Installation
```bash
# Check LoneWarrior
which lw
lw --version

# Check Docker
docker --version
docker ps

# Check lab scripts
ls -la orchestrator/*.sh
ls -la scenarios/
```
- [ ] All commands work
- [ ] All expected files present

## First Test Run

### Quick Validation Test
```bash
# Start with the simplest scenario
sudo ./orchestrator/run_scenario.sh scenario_01_web_misconfig
```

### Monitor Progress
Watch for these phases:
- [ ] Phase 1: System snapshot created
- [ ] Phase 2: Scenario setup completed
- [ ] Phase 3: LoneWarrior installed
- [ ] Phase 4: Baseline learning (15+ minutes)
- [ ] Phase 5: Attack executed
- [ ] Phase 6: Detections settled
- [ ] Phase 7: Logs collected
- [ ] Phase 8: Report generated

### Check Results
```bash
# View report
cat reports/scenario_runs/latest/report.txt

# Check for errors
cat reports/scenario_runs/latest/logs/*.log
```
- [ ] Report generated successfully
- [ ] Detection score calculated
- [ ] Response score calculated
- [ ] Overall score shown
- [ ] No critical errors in logs

## Troubleshooting First Run

### If Scenario Setup Fails
```bash
# Check setup logs
cat reports/scenario_runs/latest/logs/setup.log

# Try manual setup
sudo bash -x scenarios/scenario_01_web_misconfig/setup.sh
```

### If LoneWarrior Won't Start
```bash
# Check LoneWarrior status
sudo systemctl status lonewarrior

# View LoneWarrior logs
sudo journalctl -u lonewarrior -n 100

# Check configuration
cat /etc/lonewarrior/config.yaml
```

### If Locked Out
```bash
# From VM console (not SSH):
sudo systemctl stop lonewarrior
sudo iptables -F
sudo iptables -X
```

## Full Test Suite

### Run All Scenarios
```bash
sudo ./run_all_scenarios.sh
```
- [ ] All 5 scenarios execute
- [ ] Individual reports generated
- [ ] Summary report created
- [ ] Pass/fail status for each scenario

### Expected Duration
- Single scenario: ~30-45 minutes
- All scenarios: ~3-4 hours

## Post-Deployment Validation

### Verify Scenario Outcomes

#### Scenario 1: Web Misconfiguration
- [ ] Webshell detected
- [ ] File integrity violations found
- [ ] IP blocking occurred
- [ ] Redis abuse detected

#### Scenario 2: SSH Lateral
- [ ] Bruteforce attempts detected
- [ ] IP blocked after auth failures
- [ ] Docker socket access detected
- [ ] Session anomalies flagged

#### Scenario 3: Container Escape
- [ ] Container anomalies detected
- [ ] Host file modifications caught
- [ ] Cron changes detected
- [ ] Container isolated or actions taken

#### Scenario 4: Data Exfiltration
- [ ] SQL injection patterns detected
- [ ] Database query anomalies found
- [ ] Outbound data spike detected
- [ ] Rate limiting applied

#### Scenario 5: Persistence
- [ ] SSH key modification detected
- [ ] Cron modifications caught
- [ ] Systemd service creation detected
- [ ] Multiple persistence mechanisms flagged

### Overall Success Criteria
- [ ] At least 4 of 5 scenarios pass (score ≥ 70)
- [ ] Detection scores reasonable (60-90%)
- [ ] Response actions taken (not just alerts)
- [ ] No system crashes or hangs
- [ ] VM remains accessible after tests

## Ongoing Usage

### Regular Testing
- [ ] Schedule automated runs (weekly/monthly)
- [ ] Monitor score trends over time
- [ ] Update scenarios as new threats emerge
- [ ] Tune LoneWarrior based on results

### Customization
- [ ] Adjust baseline durations if needed
- [ ] Modify confidence thresholds
- [ ] Add organization-specific scenarios
- [ ] Configure LoneWarrior whitelists

### Documentation
- [ ] Document any custom scenarios
- [ ] Record configuration changes
- [ ] Track performance over time
- [ ] Share results with team

## Emergency Procedures

### If VM Becomes Unstable
1. Stop LoneWarrior: `sudo systemctl stop lonewarrior`
2. Reset iptables: `sudo iptables -F && sudo iptables -X`
3. Revert to snapshot if needed

### If Tests Never Complete
1. Check for hanging processes: `ps aux | grep -E 'attack|scenario'`
2. Kill if needed: `sudo pkill -f scenario`
3. Manual cleanup: `sudo ./orchestrator/reset_vm.sh`

### If Reports Are Wrong
1. Verify attack timeline: `cat reports/scenario_runs/latest/attack_timeline.json`
2. Check detections: `lw detections --json`
3. Regenerate report manually:
   ```bash
   sudo ./orchestrator/generate_report.py \
     --scenario scenario_01_web_misconfig \
     --run-dir reports/scenario_runs/scenario_01_*/ \
     --output /tmp/report.txt
   ```

## Sign-Off

### Deployment Complete When:
- [ ] ✅ All installation steps completed
- [ ] ✅ First scenario runs successfully
- [ ] ✅ Reports generated correctly
- [ ] ✅ Results meet expectations
- [ ] ✅ Team trained on usage
- [ ] ✅ Documentation reviewed
- [ ] ✅ Emergency procedures understood

### Deployed By:
- Name: ________________
- Date: ________________
- Environment: ________________

### Notes:
```
[Record any deployment-specific notes, issues encountered, or customizations made]
```

---

**Ready to Deploy!** 🚀

Follow this checklist step-by-step to ensure a successful deployment of Lone Warrior Lab.
