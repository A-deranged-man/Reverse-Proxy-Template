#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR" || exit

echo "Pulling latest changes..."
git pull origin main

echo "Reloading nginx..."
docker compose exec nginx-proxy nginx -s reload

echo "Deploy complete!"

