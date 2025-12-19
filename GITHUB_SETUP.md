# GitHub Setup & VM Deployment Guide

## Part 1: Push to GitHub (From Windows)

### Step 1: Initialize Git Repository

```bash
cd C:\Users\shivang\OneDrive\Desktop\lw_lab

# Make git init script executable (if on Git Bash/WSL)
chmod +x git_init.sh
./git_init.sh

# Or manually:
git init
git add .
git status
```

### Step 2: Create Initial Commit

```bash
git commit -m "Initial commit: Lone Warrior Lab - Automated security testing framework

- Complete orchestration system (run, reset, collect, report)
- 5 attack scenarios (web, SSH, container, SQL, persistence)
- Automated reporting (text, JSON, HTML)
- One-command installation
- Comprehensive documentation"
```

### Step 3: Create GitHub Repository

1. Go to https://github.com/new
2. Repository name: `lone-warrior-lab`
3. Description: `Automated adversarial testing framework for LoneWarrior security agent`
4. **Public** or **Private** (your choice)
5. **Do NOT initialize** with README (we already have one)
6. Click "Create repository"

### Step 4: Push to GitHub

```bash
# Set the default branch name
git branch -M main

# Add GitHub remote (replace with your actual URL)
git remote add origin https://github.com/YOUR_USERNAME/lone-warrior-lab.git

# Push to GitHub
git push -u origin main
```

If you have 2FA enabled, you'll need a Personal Access Token:
1. Go to GitHub Settings → Developer settings → Personal access tokens → Tokens (classic)
2. Generate new token with `repo` scope
3. Use token as password when pushing

---

## Part 2: Deploy on Ubuntu VM

### Prerequisites on VM
- Ubuntu 22.04 LTS
- 8GB RAM minimum
- 40GB disk space
- Root/sudo access
- Git installed

### Deployment Order (IMPORTANT)

**Clone LoneWarrior FIRST, then the lab:**

```bash
# Step 1: Update system
sudo apt-get update
sudo apt-get install -y git

# Step 2: Clone repositories in HOME directory
cd ~

# FIRST: Clone LoneWarrior
git clone https://github.com/YOUR_USERNAME/lonewarrior.git

# SECOND: Clone Lone Warrior Lab
git clone https://github.com/YOUR_USERNAME/lone-warrior-lab.git

# Verify directory structure
ls -la
# You should see:
# lonewarrior/
# lone-warrior-lab/
```

### Expected Directory Structure

```
/home/your-user/
├── lonewarrior/          ← Clone this FIRST
│   ├── install.sh
│   ├── lonewarrior/
│   └── ...
└── lone-warrior-lab/     ← Clone this SECOND
    ├── install.sh
    ├── orchestrator/
    ├── scenarios/
    └── ...
```

### Step 3: Make Scripts Executable

```bash
cd ~/lone-warrior-lab
chmod +x setup_permissions.sh
./setup_permissions.sh
```

### Step 4: Run Installation

```bash
# This will:
# - Install all required packages
# - Install LoneWarrior from ../lonewarrior
# - Set up lab infrastructure
sudo ./install.sh
```

Expected output:
```
==========================================
Lone Warrior Lab - Installation
==========================================
Step 1/5: Installing baseline packages...
Step 2/5: Installing LoneWarrior agent...
Step 3/5: Setting up lab directories...
Step 4/5: Setting script permissions...
Step 5/5: Creating convenience symlinks...
✓ Installation Complete!
```

### Step 5: Run First Test

```bash
# Run a single scenario (30-45 minutes)
sudo ./orchestrator/run_scenario.sh scenario_01_web_misconfig

# Or run all scenarios (3-4 hours)
sudo ./run_all_scenarios.sh
```

### Step 6: View Results

```bash
# View text report
cat reports/scenario_runs/latest/report.txt

# View JSON report
cat reports/scenario_runs/latest/report.json

# Copy HTML report to local machine for viewing
# On VM:
cat reports/scenario_runs/latest/report.html

# Then copy content to local machine and open in browser
```

---

## Troubleshooting

### If LoneWarrior Not Found During Install

```bash
# Verify LoneWarrior exists
ls -la ~/lonewarrior

# If missing, clone it:
cd ~
git clone https://github.com/YOUR_USERNAME/lonewarrior.git

# Then retry install
cd ~/lone-warrior-lab
sudo ./install.sh
```

### If Installation Fails

```bash
# Check the specific error
# Most common issues:
# 1. LoneWarrior not in parent directory
# 2. Not running as root (need sudo)
# 3. Network issues downloading packages

# View detailed logs
sudo journalctl -xe
```

### If Locked Out of VM

```bash
# From VM console (not SSH):
sudo systemctl stop lonewarrior
sudo iptables -F
sudo iptables -X
sudo systemctl restart ssh
```

---

## Quick Command Reference

### On Windows (Git Bash/PowerShell)
```bash
cd C:\Users\shivang\OneDrive\Desktop\lw_lab
git init
git add .
git commit -m "Initial commit: Lone Warrior Lab testing framework"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/lone-warrior-lab.git
git push -u origin main
```

### On Ubuntu VM
```bash
# Clone (LoneWarrior first!)
cd ~
git clone https://github.com/YOUR_USERNAME/lonewarrior.git
git clone https://github.com/YOUR_USERNAME/lone-warrior-lab.git

# Install
cd ~/lone-warrior-lab
chmod +x setup_permissions.sh && ./setup_permissions.sh
sudo ./install.sh

# Test
sudo ./orchestrator/run_scenario.sh scenario_01_web_misconfig

# View results
cat reports/scenario_runs/latest/report.txt
```

---

## Repository URLs to Update

Before pushing, update these placeholders in your files:

1. **README.md**: Line 14
   ```bash
   curl -sSL https://raw.githubusercontent.com/YOUR_USERNAME/lonewarrior/main/install.sh | sudo bash
   ```

2. **README.md**: Lines 214-217
   ```
   - **Issues**: [GitHub Issues](https://github.com/YOUR_USERNAME/lonewarrior/issues)
   ```

Replace `YOUR_USERNAME` with your actual GitHub username after creating the repositories.

---

## Summary

**Order of Operations:**

1. **On Windows**: Push lw_lab to GitHub
2. **On VM**: Clone lonewarrior (FIRST)
3. **On VM**: Clone lone-warrior-lab (SECOND)
4. **On VM**: Run install.sh
5. **On VM**: Run tests

This ensures the lab installation script can find and install LoneWarrior correctly.

---

**Ready to Deploy!** 🚀
