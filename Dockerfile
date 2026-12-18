# Evolution API + PostgreSQL in one container
FROM node:20-slim

ENV DEBIAN_FRONTEND=noninteractive

# Install PostgreSQL 15, supervisor, curl
RUN apt-get update && apt-get install -y --no-install-recommends \
    postgresql postgresql-client \
    supervisor curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Copy Evolution API from official image
COPY --from=evoapicloud/evolution-api:latest /evolution /evolution

# Confirm dist/main.js exists and show prisma schemas
RUN echo "=== dist/main.js ===" && ls -lh /evolution/dist/main.js \
    && echo "=== Prisma schemas ===" && find /evolution/prisma -name '*.prisma' 2>/dev/null || echo "none found"

RUN mkdir -p /var/run/postgresql /var/log/supervisor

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

HEALTHCHECK --interval=20s --timeout=10s --start-period=120s --retries=5 \
    CMD curl -sf http://localhost:8080/ || exit 1

CMD ["/entrypoint.sh"]
