#!/usr/bin/env bash
set -euo pipefail

# Standalone restore helper for RUA SIS (NocoBase 2.2 + PostgreSQL 18)
# Restores result.sql (pg_dump -Fc custom format) into the running postgres container.

DUMP_FILE="${1:-result.sql}"
CONTAINER="${PG_CONTAINER:-postgres}"
DB_USER="${DB_USER:-postgres}"
DB_NAME="${DB_DATABASE:-erp}"
NOCOBASE_CONTAINER="${NOCOBASE_CONTAINER:-nocobase}"

if [ ! -f "$DUMP_FILE" ]; then
  echo "Error: dump file '$DUMP_FILE' not found." >&2
  exit 1
fi

echo "==> Copying '$DUMP_FILE' into container '$CONTAINER'..."
docker cp "$DUMP_FILE" "${CONTAINER}:/tmp/rua_restore.sql"

echo "==> Restoring database '$DB_NAME' via pg_restore..."
docker exec "$CONTAINER" pg_restore \
  -U "$DB_USER" \
  -d "$DB_NAME" \
  --clean \
  --if-exists \
  --no-owner \
  /tmp/rua_restore.sql

docker exec "$CONTAINER" rm -f /tmp/rua_restore.sql

echo "==> Restarting NocoBase container '$NOCOBASE_CONTAINER' to reload schemas & UI..."
docker restart "$NOCOBASE_CONTAINER" >/dev/null

echo "==> Done! Wait ~10-15s then open http://localhost:13000 (nocobase / admin123)."
