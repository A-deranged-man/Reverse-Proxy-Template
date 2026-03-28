#!/bin/bash

# Get the directory of this script
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Determine the real user (even if running with sudo)
USER_NAME="${SUDO_USER:-$(whoami)}"

# Change to the site directory
cd "$SCRIPT_DIR/site" || exit

echo "Setting development-friendly permissions for user '$USER_NAME'..."

# Make the invoking user the owner, keep group as www-data
chown -R "$USER_NAME":www-data .

# Make directories rwxrwxr-x (2775 = group writable + setgid so new files inherit group)
find . -type d -exec chmod 2775 {} \;

# Make files rw-rw-r-- (owner and group writable)
find . -type f -exec chmod 0664 {} \;

echo "Permissions applied. Owner is '$USER_NAME', group is 'www-data'. IntelliJ should now allow edits."