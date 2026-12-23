#!/bin/sh
set -eu

echo "[entrypoint] Bootstrapping X Archive Explorer..."

MIGRATION_STATE="$(python -m scripts.detect_legacy_db)"

if [ "$MIGRATION_STATE" = "STAMP_HEAD" ]; then
  echo "[entrypoint] Current schema detected without Alembic history. Stamping head..."
  flask --app run.py db stamp head
elif [ "$MIGRATION_STATE" = "STAMP_V1" ]; then
  echo "[entrypoint] Previous schema detected without Alembic history. Stamping its revision..."
  flask --app run.py db stamp 8b1f6d2a77c4
fi

echo "[entrypoint] Applying database migrations..."
flask --app run.py db upgrade

echo "[entrypoint] Starting process: $*"
exec "$@"
