#!/usr/bin/env bash
# Genera tráfico contra el balanceador para ver movimiento en Grafana.
# Uso: ./generar-trafico.sh [URL] [segundos]
URL=${1:-http://localhost}
DUR=${2:-120}
FIN=$((SECONDS + DUR))
echo "Enviando peticiones a $URL durante $DUR s..."
while [ $SECONDS -lt $FIN ]; do
  for i in $(seq 1 20); do curl -s -o /dev/null "$URL" & done
  wait
  sleep 0.2
done
echo "Listo."
