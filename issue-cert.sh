#!/bin/bash

# Issue SSL certificates for all domains configured in conf.d/
# Domains are discovered from filenames matching 10-*.conf (excluding 10-example.conf)
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# Discover domains from conf.d filenames
DOMAINS=()
for conf in conf.d/10-*.conf; do
  filename="$(basename "$conf" .conf)"
  domain="${filename#10-}"
  if [ "$domain" = "example" ]; then
    continue
  fi
  DOMAINS+=("$domain")
done

if [ ${#DOMAINS[@]} -eq 0 ]; then
  echo "No domains found in conf.d/ (looked for 10-*.conf, excluding 10-example.conf)"
  exit 1
fi

echo "Discovered ${#DOMAINS[@]} domain(s): ${DOMAINS[*]}"
echo ""

FAILED=()
for DOMAIN in "${DOMAINS[@]}"; do
  echo "Issuing SSL certificate for ${DOMAIN} and *.${DOMAIN}..."
  if docker compose exec certbot certbot certonly \
    --dns-cloudflare \
    --dns-cloudflare-credentials /etc/certbot/cloudflare.ini \
    -d "${DOMAIN}" \
    -d "*.${DOMAIN}" \
    --non-interactive \
    --agree-tos \
    --register-unsafely-without-email; then
    echo "Certificate for ${DOMAIN} issued successfully."
  else
    echo "ERROR: Failed to issue certificate for ${DOMAIN}"
    FAILED+=("$DOMAIN")
  fi
  echo ""
done

echo "Reloading nginx configuration..."
docker compose exec nginx-proxy nginx -s reload

if [ ${#FAILED[@]} -gt 0 ]; then
  echo "WARNING: Failed to issue certificates for: ${FAILED[*]}"
  exit 1
else
  echo "All certificates issued successfully."
fi

