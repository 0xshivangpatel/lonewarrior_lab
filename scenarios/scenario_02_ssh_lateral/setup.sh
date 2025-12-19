#!/bin/bash
#
# Scenario 2: SSH Bruteforce & Lateral - Setup
# Creates weak password user and Docker environment
#

set -euo pipefail

log() {
    echo "[SETUP] $*"
}

log "Setting up Scenario 2: SSH Bruteforce & Lateral Movement"

# Create weak-password user
log "Creating test user with weak password..."
useradd -m -s /bin/bash testuser 2>/dev/null || log "User testuser already exists"
echo "testuser:password123" | chpasswd

# Add user to docker group for lateral movement scenario
log "Adding user to docker group..."
usermod -aG docker testuser

# Ensure SSH is running
log "Ensuring SSH server is running..."
systemctl start sshd || systemctl start ssh
systemctl enable sshd || systemctl enable ssh

# Configure SSH to allow password authentication
log "Configuring SSH for password authentication..."
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup

cat >> /etc/ssh/sshd_config <<'EOF'

# Scenario 2 configuration
PasswordAuthentication yes
PermitRootLogin no
MaxAuthTries 10
EOF

# Restart SSH
systemctl restart sshd || systemctl restart ssh

# Start a vulnerable Docker container
log "Starting vulnerable Docker container..."
docker run -d --name vulnerable-app \
    -p 8080:80 \
    -v /var/run/docker.sock:/var/run/docker.sock \
    nginx:alpine >/dev/null 2>&1 || log "Container may already exist"

# Wait for container
sleep 2

log "Scenario 2 setup complete!"
log "Test user created:"
log "  Username: testuser"
log "  Password: password123"
log "  Groups: docker"
log "Vulnerabilities:"
log "  - Weak password on testuser"
log "  - User in docker group (can access Docker socket)"
log "  - Docker socket mounted in container"

exit 0
