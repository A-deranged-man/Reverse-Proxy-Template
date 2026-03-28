#!/bin/bash

# Renew all SSL certificates using the certbot container, then reload nginx
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "Renewing SSL certificates..."
docker compose exec certbot certbot renew \
  --dns-cloudflare \
  --dns-cloudflare-credentials /etc/certbot/cloudflare.ini \
  --quiet

echo "Reloading nginx configuration..."
docker compose exec nginx-proxy nginx -s reload

echo "Certificate renewal complete."

