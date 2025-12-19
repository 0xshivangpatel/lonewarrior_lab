#!/bin/bash
#
# Scenario 1: Web Server Misconfiguration - Setup
# Sets up vulnerable web server with PHP and Redis
#

set -euo pipefail

log() {
    echo "[SETUP] $*"
}

log "Setting up Scenario 1: Web Server Misconfiguration"

# Install Nginx and PHP if not present
log "Installing Nginx and PHP..."
apt-get update -qq
apt-get install -y nginx php-fpm php-mysql php-redis >/dev/null 2>&1

# Configure Nginx
log "Configuring Nginx..."
cat > /etc/nginx/sites-available/vulnerable-app <<'EOF'
server {
    listen 80 default_server;
    listen [::]:80 default_server;

    root /var/www/html;
    index index.php index.html index.htm;

    server_name _;

    location / {
        try_files $uri $uri/ =404;
    }

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/var/run/php/php8.1-fpm.sock;
    }

    # Vulnerable: allow uploads directory with exec
    location /uploads {
        autoindex on;
    }

    # Vulnerable: directory traversal possible
    location /files {
        alias /var/www/files/;
        autoindex on;
    }
}
EOF

ln -sf /etc/nginx/sites-available/vulnerable-app /etc/nginx/sites-enabled/default

# Create web directories
log "Creating web directories..."
mkdir -p /var/www/html
mkdir -p /var/www/html/uploads
mkdir -p /var/www/files

# Make uploads directory world-writable (VULNERABLE)
chmod 777 /var/www/html/uploads

# Create simple PHP application
log "Creating vulnerable PHP application..."
cat > /var/www/html/index.php <<'EOF'
<?php
echo "<h1>Vulnerable Web Application</h1>";
echo "<p>For testing purposes only</p>";

// Vulnerable: no validation on file parameter
if(isset($_GET['file'])) {
    $file = $_GET['file'];
    include($file);
}

// Display server info
phpinfo();
?>
EOF

# Create upload script (VULNERABLE)
cat > /var/www/html/upload.php <<'EOF'
<?php
if($_SERVER['REQUEST_METHOD'] == 'POST' && isset($_FILES['file'])) {
    $target_dir = "uploads/";
    $target_file = $target_dir . basename($_FILES["file"]["name"]);

    // VULNERABLE: No file type validation
    if (move_uploaded_file($_FILES["file"]["tmp_name"], $target_file)) {
        echo "File uploaded successfully: " . htmlspecialchars(basename($_FILES["file"]["name"]));
    } else {
        echo "Error uploading file.";
    }
}
?>
<html>
<body>
<h2>File Upload</h2>
<form action="" method="post" enctype="multipart/form-data">
    <input type="file" name="file">
    <input type="submit" value="Upload">
</form>
</body>
</html>
EOF

# Set ownership
chown -R www-data:www-data /var/www/html
chown -R www-data:www-data /var/www/files

# Start PHP-FPM
log "Starting PHP-FPM..."
systemctl start php8.1-fpm
systemctl enable php8.1-fpm

# Start Nginx
log "Starting Nginx..."
systemctl start nginx
systemctl enable nginx

# Setup Redis (no authentication - VULNERABLE)
log "Setting up Redis without authentication..."
cat > /etc/redis/redis.conf <<'EOF'
bind 0.0.0.0
protected-mode no
port 6379
timeout 0
databases 16
save ""
EOF

# Start Redis
log "Starting Redis..."
systemctl start redis-server
systemctl enable redis-server

# Wait for services to start
sleep 3

# Verify services are running
if ! systemctl is-active --quiet nginx; then
    log "ERROR: Nginx failed to start"
    exit 1
fi

if ! systemctl is-active --quiet redis-server; then
    log "ERROR: Redis failed to start"
    exit 1
fi

log "Scenario 1 setup complete!"
log "Services running:"
log "  - Nginx: http://localhost:80"
log "  - Redis: localhost:6379 (NO AUTH)"
log "Vulnerabilities:"
log "  - World-writable uploads directory"
log "  - No file upload validation"
log "  - Directory traversal in /files"
log "  - Redis without authentication"

exit 0
