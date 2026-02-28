#!/bin/bash
# ============================================================
# startup.sh — VM Instance Startup Script
# Runs automatically on every new instance created by MIG
# ============================================================

set -euo pipefail

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a /var/log/startup.log; }

log "Starting VM initialization..."

# ---- System Updates ----
log "Updating system packages..."
apt-get update -y
apt-get upgrade -y

# ---- Install Nginx ----
log "Installing Nginx..."
apt-get install -y nginx curl

# ---- Configure Nginx ----
cat > /etc/nginx/sites-available/default << 'EOF'
server {
    listen 80 default_server;
    server_name _;

    # Health check endpoint for GCP Load Balancer
    location /health {
        access_log off;
        return 200 '{"status":"healthy","instance":"'"$(hostname)"'"}';
        add_header Content-Type application/json;
    }

    location / {
        root /var/www/html;
        index index.html;
    }
}
EOF

# ---- Create sample index page ----
INSTANCE_NAME=$(curl -s "http://metadata.google.internal/computeMetadata/v1/instance/name" -H "Metadata-Flavor: Google" || echo "unknown")
ZONE=$(curl -s "http://metadata.google.internal/computeMetadata/v1/instance/zone" -H "Metadata-Flavor: Google" | awk -F/ '{print $NF}' || echo "unknown")

cat > /var/www/html/index.html << EOF
<!DOCTYPE html>
<html>
<head><title>GCP VM Instance</title></head>
<body>
<h1>GCP Infrastructure - Running</h1>
<p>Instance: <strong>$INSTANCE_NAME</strong></p>
<p>Zone: <strong>$ZONE</strong></p>
<p>Started: <strong>$(date)</strong></p>
</body>
</html>
EOF

# ---- Start and enable Nginx ----
systemctl enable nginx
systemctl restart nginx
log "Nginx started successfully"

# ---- Install Cloud Monitoring agent ----
log "Installing Cloud Monitoring agent..."
curl -sSO https://dl.google.com/cloudagents/add-google-cloud-ops-agent-repo.sh
bash add-google-cloud-ops-agent-repo.sh --also-install
systemctl enable google-cloud-ops-agent
systemctl start google-cloud-ops-agent
log "Monitoring agent installed and running"

log "VM initialization complete!"
