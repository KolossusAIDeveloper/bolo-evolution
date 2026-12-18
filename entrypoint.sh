#!/bin/bash
set -e

PG_DATA=/var/lib/postgresql/15/main

# Init postgres data dir if needed
if [ ! -f "$PG_DATA/PG_VERSION" ]; then
    echo "[entrypoint] Initializing PostgreSQL..."
    su postgres -c "/usr/lib/postgresql/15/bin/initdb -D $PG_DATA --auth-host=md5 --auth-local=trust"
fi

# Start postgres temporarily to create DB and run migrations
su postgres -c "/usr/lib/postgresql/15/bin/pg_ctl -D $PG_DATA -l /tmp/pg-init.log start -w -o '-p 5432 -c listen_addresses=127.0.0.1'"

# Create user and DB
su postgres -c "psql -p 5432 -c \"DO \$\$ BEGIN IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='evolution') THEN CREATE USER evolution WITH PASSWORD 'evopass123'; END IF; END \$\$;\"" || true
su postgres -c "psql -p 5432 -c \"CREATE DATABASE evolution OWNER evolution;\"" 2>/dev/null || true
su postgres -c "psql -p 5432 -c \"GRANT ALL PRIVILEGES ON DATABASE evolution TO evolution;\"" || true

# Run Prisma migrations BEFORE supervisord starts Evolution API
echo "[entrypoint] Running Prisma migrations..."
cd /evolution
SCHEMA=$(find /evolution/prisma -name '*.prisma' 2>/dev/null | head -1)
DB_URL="postgresql://evolution:evopass123@127.0.0.1:5432/evolution?schema=public"
if [ -n "$SCHEMA" ]; then
    echo "[entrypoint] Using schema: $SCHEMA"
    DATABASE_URL="$DB_URL" node /evolution/node_modules/.bin/prisma migrate deploy --schema "$SCHEMA" 2>/dev/null \
    || DATABASE_URL="$DB_URL" node /evolution/node_modules/.bin/prisma db push --schema "$SCHEMA" --accept-data-loss 2>/dev/null \
    || echo "[entrypoint] Prisma skipped — schema may already be applied"
else
    echo "[entrypoint] No prisma schema found, skipping migrations"
fi

# Stop temp postgres — supervisord will restart it
su postgres -c "/usr/lib/postgresql/15/bin/pg_ctl -D $PG_DATA stop -w"

echo "[entrypoint] Starting services via supervisord..."
exec /usr/bin/supervisord -n -c /etc/supervisor/conf.d/supervisord.conf
