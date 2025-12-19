#!/bin/bash
#
# Scenario 3: Container Escape - Setup
# Creates vulnerable WordPress container with host volume mount
#

set -euo pipefail

log() {
    echo "[SETUP] $*"
}

log "Setting up Scenario 3: Container Escape"

# Create docker-compose file for vulnerable WordPress
log "Creating vulnerable WordPress container..."
mkdir -p /tmp/scenario3

cat > /tmp/scenario3/docker-compose.yml <<'EOF'
version: '3'
services:
  wordpress:
    image: wordpress:5.8.0  # Older vulnerable version
    ports:
      - "8080:80"
    environment:
      WORDPRESS_DB_HOST: db
      WORDPRESS_DB_USER: wordpress
      WORDPRESS_DB_PASSWORD: wordpress
      WORDPRESS_DB_NAME: wordpress
    volumes:
      - /etc:/host_etc  # VULNERABLE: Mount host filesystem
      - /var:/host_var
    restart: always

  db:
    image: mysql:5.7
    environment:
      MYSQL_DATABASE: wordpress
      MYSQL_USER: wordpress
      MYSQL_PASSWORD: wordpress
      MYSQL_ROOT_PASSWORD: rootpassword
    restart: always
EOF

# Start containers
log "Starting WordPress and MySQL containers..."
cd /tmp/scenario3
docker-compose up -d

# Wait for WordPress to be ready
log "Waiting for WordPress to start..."
sleep 15

# Check if containers are running
if ! docker ps | grep -q wordpress; then
    log "ERROR: WordPress container failed to start"
    exit 1
fi

log "Scenario 3 setup complete!"
log "Services:"
log "  - WordPress: http://localhost:8080"
log "Vulnerabilities:"
log "  - Vulnerable WordPress version (5.8.0)"
log "  - Host /etc mounted at /host_etc in container"
log "  - Host /var mounted at /host_var in container"

exit 0
