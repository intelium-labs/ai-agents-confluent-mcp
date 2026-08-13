#!/usr/bin/env bash
# Checagem rápida de saúde de cada serviço do stack.

set -euo pipefail

check() {
  local name="$1"
  local url="$2"
  local code
  code=$(curl -s -o /dev/null -w "%{http_code}" "$url" || echo "000")
  if [[ "$code" == "000" ]]; then
    echo "  [FALHOU] $name ($url) -- sem resposta"
  else
    echo "  [OK]     $name ($url) -- HTTP $code"
  fi
}

echo "Checando containers..."
docker compose -f "$(dirname "${BASH_SOURCE[0]}")/../docker/docker-compose.yml" ps

echo ""
echo "Checando endpoints HTTP..."
check "Kafka UI"        "http://localhost:8080"
check "Schema Registry" "http://localhost:8081/subjects"
check "Kafka Connect"   "http://localhost:8083/connectors"
check "Flink Web UI"    "http://localhost:8091"
check "MCP server"      "http://127.0.0.1:3001/mcp"

echo ""
echo "Nota: o MCP server deve responder HTTP 400 num GET simples -- isso é"
echo "esperado (ele so aceita POST JSON-RPC). 000 significa que nao esta"
echo "respondendo de verdade."
