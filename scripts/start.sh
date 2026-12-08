#!/usr/bin/env bash
# Levanta todo en el orden correcto. Uso: ./scripts/start.sh
set -e
cd "$(dirname "$0")/.."
(cd proyecto  && docker compose up -d --build)
(cd monitoreo && docker compose up -d)
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
