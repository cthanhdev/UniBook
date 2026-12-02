#!/usr/bin/env bash
set -euo pipefail

COMPOSE_FILE="backend/docker-compose.yml"
ENV_FILE="backend/.env"
if [ ! -f "$ENV_FILE" ]; then
  cp backend/.env.example "$ENV_FILE"
fi

echo "==> [1/6] Booting 4-block Docker Compose stack..."
docker compose -f "$COMPOSE_FILE" --env-file "$ENV_FILE" up -d --build

echo "==> [2/6] Waiting for all 5 containers to become healthy..."
CONTAINERS=(
  unibook-postgres
  unibook-ocr-python
  unibook-spring-api-1
  unibook-spring-api-2
  unibook-gateway-pingora
)
for c in "${CONTAINERS[@]}"; do
  for _ in $(seq 1 60); do
    status=$(docker inspect --format '{{.State.Health.Status}}' "$c" 2>/dev/null || echo "starting")
    if [ "$status" = "healthy" ]; then
      echo "  [OK] $c -> healthy"
      break
    fi
    sleep 3
  done
  [ "$(docker inspect --format '{{.State.Health.Status}}' "$c")" = "healthy" ]
done

echo "==> [3/6] Verifying Pingora Round-Robin LB..."
hits=""
for _ in $(seq 1 10); do
  hits="$hits $(curl -fsS http://localhost:8080/api/v1/system/ping)"
done
echo "$hits" | grep -q "spring-api-1"
echo "$hits" | grep -q "spring-api-2"
echo "  [OK] Both spring-api-1 and spring-api-2 served traffic."

echo "==> [4/6] Verifying Pingora Failover..."
docker stop unibook-spring-api-1 >/dev/null
sleep 12
for _ in $(seq 1 4); do
  curl -fsS http://localhost:8080/api/v1/system/ping | grep -q "spring-api-2"
done
docker start unibook-spring-api-1 >/dev/null
sleep 15
echo "  [OK] Failover to spring-api-2 verified."

echo "==> [5/6] Verifying Rate Limit (429) & OCR Isolation..."
got429=0
for _ in $(seq 1 15); do
  code=$(curl -s -o /dev/null -w '%{http_code}' -X POST http://localhost:8080/api/v1/auth/otp/request)
  if [ "$code" = "429" ]; then
    got429=1
    break
  fi
done
[ "$got429" = "1" ]
echo "  [OK] Rate limiting returned HTTP 429."

[ -z "$(docker port unibook-ocr-python)" ]
echo "  [OK] ocr-python has zero published host ports."

secret_code=$(docker exec unibook-spring-api-1 curl -s -o /dev/null -w '%{http_code}' http://ocr-python:8000/internal/ping)
[ "$secret_code" = "401" ]
echo "  [OK] ocr-python rejected missing X-Internal-Secret with 401."

echo "==> [6/6] Running pytest inside ocr-python..."
docker exec -e OCR_SKIP_MODEL_WARMUP=true unibook-ocr-python python -m pytest -q
echo "ALL PHASE 0 CHECKS PASSED!"
