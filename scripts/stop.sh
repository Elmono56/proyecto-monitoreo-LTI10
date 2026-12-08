#!/usr/bin/env bash
# Detiene todo (conserva los datos). Uso: ./scripts/stop.sh
set -e
cd "$(dirname "$0")/.."
(cd monitoreo && docker compose down)
(cd proyecto  && docker compose down)
