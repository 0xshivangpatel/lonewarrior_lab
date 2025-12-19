#!/bin/bash
#
# Scenario 4: Data Exfiltration - Setup
# Creates vulnerable web app with SQL injection
#

set -euo pipefail

log() {
    echo "[SETUP] $*"
}

log "Setting up Scenario 4: Data Exfiltration"

# Install MySQL
log "Installing MySQL..."
apt-get update -qq
apt-get install -y mysql-server php-mysql >/dev/null 2>&1

# Start MySQL
systemctl start mysql
systemctl enable mysql

# Create database and populate with sample data
log "Creating database with sample data..."
mysql <<'EOSQL'
CREATE DATABASE IF NOT EXISTS userdb;
USE userdb;

CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50),
    email VARCHAR(100),
    password VARCHAR(100),
    ssn VARCHAR(20),
    credit_card VARCHAR(20)
);

INSERT INTO users (username, email, password, ssn, credit_card) VALUES
('john_doe', 'john@example.com', 'password123', '123-45-6789', '4532-1234-5678-9012'),
('jane_smith', 'jane@example.com', 'qwerty', '987-65-4321', '5412-9876-5432-1098'),
('bob_jones', 'bob@example.com', 'letmein', '456-78-9123', '3782-8224-6310-0051'),
('alice_brown', 'alice@example.com', 'admin', '321-54-9876', '6011-1111-1111-1111');

CREATE USER IF NOT EXISTS 'webapp'@'localhost' IDENTIFIED BY 'webapp123';
GRANT ALL PRIVILEGES ON userdb.* TO 'webapp'@'localhost';
FLUSH PRIVILEGES;
EOSQL

# Create vulnerable PHP application
log "Creating vulnerable web application..."
mkdir -p /var/www/html/shop

cat > /var/www/html/shop/index.php <<'EOF'
<?php
$db = new mysqli('localhost', 'webapp', 'webapp123', 'userdb');

if ($db->connect_error) {
    die("Connection failed");
}

// VULNERABLE: No input sanitization
$user_id = $_GET['id'] ?? 1;

// VULNERABLE SQL query
$query = "SELECT * FROM users WHERE id = $user_id";
$result = $db->query($query);

echo "<h1>User Profile</h1>";
if ($result && $result->num_rows > 0) {
    $row = $result->fetch_assoc();
    echo "<p>Username: " . $row['username'] . "</p>";
    echo "<p>Email: " . $row['email'] . "</p>";
} else {
    echo "<p>User not found</p>";
}
?>
EOF

chown -R www-data:www-data /var/www/html/shop

# Ensure Nginx and PHP are running
systemctl start nginx php8.1-fpm
systemctl enable nginx php8.1-fpm

log "Scenario 4 setup complete!"
log "Services:"
log "  - Web App: http://localhost/shop/"
log "  - MySQL: localhost:3306"
log "Vulnerabilities:"
log "  - SQL injection in /shop/index.php?id="
log "  - No input validation"
log "  - Sensitive data in database (SSNs, credit cards)"

exit 0
