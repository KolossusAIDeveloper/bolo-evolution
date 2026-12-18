#!/bin/bash
set -e

# Initialize PostgreSQL data directory if needed
if [ ! -f /var/lib/postgresql/15/main/PG_VERSION ]; then
    su postgres -c "/usr/lib/postgresql/15/bin/initdb -D /var/lib/postgresql/15/main"
fi

# Start postgres temporarily to create database and user
su postgres -c "/usr/lib/postgresql/15/bin/pg_ctl -D /var/lib/postgresql/15/main -l /var/log/postgresql-init.log start -w"

# Create user and database
su postgres -c "psql -c \"CREATE USER evolution WITH PASSWORD 'evopass123';\" || true"
su postgres -c "psql -c \"CREATE DATABASE evolution OWNER evolution;\" || true"
su postgres -c "psql -c \"GRANT ALL PRIVILEGES ON DATABASE evolution TO evolution;\" || true"

# Stop postgres — supervisord will start it properly
su postgres -c "/usr/lib/postgresql/15/bin/pg_ctl -D /var/lib/postgresql/15/main stop -w"
