#!/bin/bash
set -e

# Wait for apt lock
while fuser /var/lib/dpkg/lock >/dev/null 2>&1; do sleep 1; done
while fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1; do sleep 1; done
while fuser /var/cache/apt/archives/lock >/dev/null 2>&1; do sleep 1; done

# Install Node.js
apt-get update
apt-get install -y curl
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt-get install -y nodejs

# Create the app directory
mkdir -p /opt/app
cd /opt/app

# Create the Node.js application
cat << 'EOF' > server.js
const http = require('http');

const PORT = process.env.PORT || 8080;

const server = http.createServer((req, res) => {
  if (req.url === '/healthz') {
    res.writeHead(200, { 'Content-Type': 'text/plain' });
    res.end('OK\n');
  } else {
    res.writeHead(404, { 'Content-Type': 'text/plain' });
    res.end('Not Found\n');
  }
});

server.listen(PORT, () => {
  console.log(`Server listening on port $${PORT}`);
});
EOF

# Create a systemd service for the app
cat << EOF > /etc/systemd/system/nodeapp.service
[Unit]
Description=Node.js Healthcheck App
After=network.target

[Service]
ExecStart=/usr/bin/node /opt/app/server.js
WorkingDirectory=/opt/app
Restart=always
User=nobody
Group=nogroup
Environment=PORT=${APP_PORT}

[Install]
WantedBy=multi-user.target
EOF

# Start the service
systemctl daemon-reload
systemctl enable nodeapp
systemctl start nodeapp
