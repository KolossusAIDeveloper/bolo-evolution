# Evolution API bundled with PostgreSQL + supervisord in one container
FROM node:20-slim

ENV DEBIAN_FRONTEND=noninteractive

# Install PostgreSQL 15, supervisor
RUN apt-get update && apt-get install -y --no-install-recommends \
    postgresql postgresql-client \
    supervisor curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Install Evolution API globally
RUN npm install -g @evolution-api/evolution-api@latest 2>/dev/null || true

# If npm global install fails, pull from GitHub release
RUN if ! command -v evolution-server >/dev/null 2>&1; then \
      curl -fsSL https://github.com/EvolutionAPI/evolution-api/releases/latest/download/evolution-api.tar.gz \
        -o /tmp/evo.tar.gz 2>/dev/null || true; \
    fi

WORKDIR /evolution

# Use the official Docker image approach — copy from official image
COPY --from=evoapicloud/evolution-api:latest /evolution /evolution

# Postgres setup script
RUN mkdir -p /docker-entrypoint-initdb.d /var/run/postgresql /var/log/supervisor
COPY init-db.sh /init-db.sh
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /init-db.sh /entrypoint.sh

ENV SERVER_URL=https://bolo-evolution.kolossusai.cloud \
    AUTHENTICATION_API_KEY=f0c136c75650029bd6875bb49f97ad2c135ee1d01edb4e80 \
    DATABASE_ENABLED=true \
    DATABASE_PROVIDER=postgresql \
    DATABASE_CONNECTION_URI=postgresql://evolution:evopass123@127.0.0.1:5432/evolution?schema=public \
    DATABASE_CONNECTION_CLIENT_NAME=bolo_seva \
    CACHE_REDIS_ENABLED=false \
    CACHE_LOCAL_ENABLED=true \
    CONFIG_SESSION_PHONE_CLIENT=Bolo\ Seva \
    LOG_LEVEL=ERROR,WARN,INFO \
    DEL_INSTANCE=false \
    PORT=8080

EXPOSE 8080

CMD ["/entrypoint.sh"]
