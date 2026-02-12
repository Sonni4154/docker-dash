# Create network if not exists (optional, Compose will create it)
docker network create qb-network 2>/dev/null || true

# Start everything
docker compose \
  -f docker-compose.yml \
  -f docker-compose.api.yml \
  -f docker-compose.frontend.yml \
  up -d --build
