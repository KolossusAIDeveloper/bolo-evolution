#!/bin/bash
set -e

# Initialize DB on first run
bash /init-db.sh

# Start all services via supervisord
exec /usr/bin/supervisord -n -c /etc/supervisor/conf.d/supervisord.conf
