#! /bin/bash
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# change to conf.d directory
cd "$SCRIPT_DIR/conf.d" || exit
# change owner and group to Apache user
chown -R www-data:www-data .
# make directories group-writable, set sticky bit
find . -type d -exec chmod 2775 {} \;
# make files group-writable
find . -type f -exec chmod 0664 {} \;