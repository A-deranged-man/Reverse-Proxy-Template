# Reverse-Proxy-Template

An Nginx reverse proxy container for routing web traffic to other services, with automated SSL certificate management via Certbot and Cloudflare DNS.

## Overview

This configuration creates an Nginx proxy container that acts as a reverse proxy, handling HTTP (port 80) and HTTPS (port 443) traffic. A companion Certbot container (with Cloudflare DNS plugin) manages SSL certificates inside a shared Docker volume.

It's designed to be part of a larger Docker-based infrastructure where multiple services need to be exposed through a single entry point.

## Features

- **Reverse Proxy**: Routes incoming web traffic to appropriate backend services
- **SSL/TLS Support**: Configured for HTTPS with SSL certificate support
- **Automated Certificates**: Certbot container with Cloudflare DNS validation for issuing and renewing certificates
- **Auto-Renewal**: Cron job on the host triggers renewal every 12 hours via the certbot container
- **Host-based Routing**: Uses host headers to direct traffic to different services
- **Persistent Configuration**: Survives container restarts unless explicitly stopped

## Configuration

### Volumes

The service mounts several directories for configuration and security:

- `./conf.d:/etc/nginx/conf.d/:ro` - Nginx configuration files (read-only)
- `/etc/hosts:/etc/hosts:ro` - Hosts file for DNS resolution (read-only)
- `letsencrypt:/etc/letsencrypt/:ro` - Let's Encrypt SSL certificates via Docker volume (read-only in nginx)
- `/etc/ssl:/etc/ssl/:ro` - System SSL certificates (read-only)
- `./certbot/cloudflare.ini:/etc/certbot/cloudflare.ini:ro` - Cloudflare API credentials (read-only)

### Network

- Uses an external Docker network named `proxynet`
- This allows the proxy to communicate with other services on the same network

### Ports

- `80:80` - HTTP traffic
- `443:443` - HTTPS traffic

## Prerequisites

1. **Nginx Configuration**: Place your Nginx configuration files in `./conf.d/` directory

2. **Cloudflare API Token**: Create a Cloudflare API token with `Zone:DNS:Edit` permissions at https://dash.cloudflare.com/profile/api-tokens

## Usage

Note: replace `mydomain.com` in the steps below with the externally reachable hostname of the site you wish to set up a proxy for.

1. Run `./setup.sh` to install all prerequisites and configure the environment
2. Edit `certbot/cloudflare.ini` and replace `YOUR_CLOUDFLARE_API_TOKEN` with your actual Cloudflare API token
3. Start the services: `docker compose up -d`
4. Issue a certificate for your domain: `./issue-cert.sh mydomain.com`
5. Copy or modify `conf.d/10-mydomain.com.conf` and rename it to match your domain (e.g., `conf.d/10-realdomain.com.conf`), then update the server_name and proxy_pass directives to point to your backend service
6. Reload nginx: `docker compose exec nginx-proxy nginx -s reload`

### Certificate Renewal

Certificates are automatically renewed by a cron job installed during setup. The job runs every 12 hours and executes `renew-certs.sh`, which:

1. Runs `certbot renew` inside the certbot container using Cloudflare DNS validation
2. Reloads the nginx configuration to pick up any renewed certificates

In the event a certificate does not need to be renewed when the script is run, it will simply exit without making changes. If a certificate is renewed, nginx will be reloaded to apply the new certificate.

To manually trigger renewal:

```bash
./renew-certs.sh
```

## File Structure

```
./
├── compose.yml
├── setup.sh
├── issue-cert.sh
├── renew-certs.sh
├── permissions.sh
├── certbot/
│   └── cloudflare.ini
└── conf.d/
    ├── includes/
    │   ├── dhparam
    │   └── proxy.conf
    ├── 00-common.conf
    └── 10-mydomain.com.conf
```

## Security Notes

- All mounted volumes in nginx are read-only (`:ro`) for enhanced security
- SSL certificates are stored in a Docker volume shared between certbot and nginx
- Cloudflare credentials file is restricted to owner-only permissions (600)
- Runs on a dedicated network isolated from other services
- If you need to make changes, run `development-permissions.sh` to set appropriate permissions that allow for modification of configuration files and credentials, remember to run `permissions.sh` after making changes to reset permissions for production use.
