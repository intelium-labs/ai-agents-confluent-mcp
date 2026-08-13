#!/usr/bin/env bash
# Sobe o cluster Kafka local + MCP server do Confluent, na mesma rede Docker.
#
# Uso: ./scripts/start-cluster.sh
#
# Requisitos: Docker + Docker Compose. Funciona em macOS, Linux e Windows
# (via WSL2 ou Git Bash) -- as imagens do Confluent publicam manifests
# linux/amd64 e linux/arm64, então o Docker escolhe a arquitetura certa
# automaticamente, inclusive em Apple Silicon.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMPOSE_DIR="$SCRIPT_DIR/../docker"

echo "Subindo o stack (Kafka, Schema Registry, Connect, Kafka UI, Flink, MCP server)..."
docker compose -f "$COMPOSE_DIR/docker-compose.yml" up -d --build

echo ""
echo "Aguardando o cluster Kafka eleger o quorum KRaft (pode levar ~30-60s)..."
sleep 15

echo ""
echo "Pronto. Serviços disponíveis:"
echo "  Kafka UI         -> http://localhost:8080"
echo "  Schema Registry  -> http://localhost:8081"
echo "  Kafka Connect    -> http://localhost:8083"
echo "  Flink Web UI     -> http://localhost:8091"
echo "  MCP server (HTTP)-> http://127.0.0.1:3001/mcp"
echo ""
echo "Rode ./scripts/verify-cluster.sh para checar a saude de tudo."
