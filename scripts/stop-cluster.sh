#!/usr/bin/env bash
# Para o cluster. Use --clean para tambem apagar os dados (volumes).
#
# Uso:
#   ./scripts/stop-cluster.sh            # preserva dados
#   ./scripts/stop-cluster.sh --clean    # apaga tudo

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMPOSE_DIR="$SCRIPT_DIR/../docker"

if [[ "${1:-}" == "--clean" ]]; then
  echo "Parando e removendo containers + volumes..."
  docker compose -f "$COMPOSE_DIR/docker-compose.yml" down -v
  rm -rf "$COMPOSE_DIR/data"
else
  echo "Parando containers (dados preservados em docker/data/)..."
  docker compose -f "$COMPOSE_DIR/docker-compose.yml" down
fi
