#!/usr/bin/env bash
set -euo pipefail

# One-time bootstrap for a Debian/Ubuntu GCP Compute Engine VM (e2-micro / e2-small).

# 1. Add 1 GB swap so e2-micro (1 GB RAM) never OOMs during Go Docker builds.
if [ ! -f /swapfile ]; then
  sudo fallocate -l 1G /swapfile
  sudo chmod 600 /swapfile
  sudo mkswap /swapfile
  sudo swapon /swapfile
  echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab >/dev/null
fi

# 2. Install Docker Engine + Compose plugin.
if ! command -v docker >/dev/null 2>&1; then
  curl -fsSL https://get.docker.com | sudo sh
  sudo usermod -aG docker "$USER"
fi

# 3. Bound container logs so a 30 GB disk never fills up.
sudo mkdir -p /etc/docker
cat <<'EOF' | sudo tee /etc/docker/daemon.json >/dev/null
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  }
}
EOF
sudo systemctl restart docker

echo "VM setup complete. Log out and back in if docker was just installed."
