#!/bin/bash

# Check and install packages on host
# Packages: docker
check_and_install() {
  if ! command -v "$1" &> /dev/null; then
    echo "$1 not found. Installing..."
    case "$1" in
      docker )
        # Remove conflicting packages if any
        for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do sudo apt-get remove $pkg; done
        # Add Docker's official GPG key:
        sudo apt-get update
        sudo apt-get install ca-certificates curl
        sudo install -m 0755 -d /etc/apt/keyrings
        sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
        sudo chmod a+r /etc/apt/keyrings/docker.asc
        # Add the repository to Apt sources:
        echo \
          "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
          $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") stable" | \
          sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
        sudo apt-get update
        # Install the Docker packages
        sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
        ;;
      *)
        echo "Unknown package: $1"
        ;;
    esac
  else
    echo "$1 is already installed."
  fi
}

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Install Docker if not present
check_and_install docker

# Docker network setup
if ! docker network ls | grep -q proxynet; then
  docker network create proxynet
else
  echo "Docker network 'proxynet' already exists."
fi

# Certbot Cloudflare credentials setup
CERTBOT_DIR="$SCRIPT_DIR/certbot"
CLOUDFLARE_INI="$CERTBOT_DIR/cloudflare.ini"
if [ ! -f "$CLOUDFLARE_INI" ]; then
  mkdir -p "$CERTBOT_DIR"
  echo "# Cloudflare API credentials for certbot" > "$CLOUDFLARE_INI"
  echo "# Get your API token at https://dash.cloudflare.com/profile/api-tokens" >> "$CLOUDFLARE_INI"
  echo "# The token needs Zone:DNS:Edit permissions for the relevant zones" >> "$CLOUDFLARE_INI"
  echo "dns_cloudflare_api_token = YOUR_CLOUDFLARE_API_TOKEN" >> "$CLOUDFLARE_INI"
  chmod 600 "$CLOUDFLARE_INI"
  echo ""
  echo "==> Created $CLOUDFLARE_INI"
  echo "==> Edit this file and replace YOUR_CLOUDFLARE_API_TOKEN with your actual token before issuing certificates."
  echo ""
else
  echo "Cloudflare credentials file already exists at $CLOUDFLARE_INI"
fi

# Make helper scripts executable
chmod +x "$SCRIPT_DIR/renew-certs.sh" "$SCRIPT_DIR/issue-cert.sh" "$SCRIPT_DIR/permissions.sh"

# Fix permissions
sudo bash "$SCRIPT_DIR/permissions.sh"

# Set up cron job for automatic certificate renewal (runs twice daily)
CRON_CMD="0 */12 * * * $SCRIPT_DIR/renew-certs.sh >> /var/log/certbot-renew.log 2>&1"
if ! crontab -l 2>/dev/null | grep -qF "renew-certs.sh"; then
  (crontab -l 2>/dev/null; echo "$CRON_CMD") | crontab -
  echo "Cron job for certificate auto-renewal installed (runs every 12 hours)."
else
  echo "Cron job for certificate auto-renewal already exists."
fi


# Setup complete message
echo ""
echo "Setup complete!"
echo ""
echo "Next steps:"
echo "  1. Edit $CLOUDFLARE_INI with your Cloudflare API token"
echo "  2. Start services: docker compose up -d"
echo "  3. Issue a certificate: ./issue-cert.sh <domain>"
