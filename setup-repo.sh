#!/usr/bin/env bash
# Inicializa o repositório e sobe para o GitHub (org intelium-labs).
#
# Uso: rode este script de dentro da pasta ai-agents-confluent-mcp/
#   chmod +x setup-repo.sh
#   ./setup-repo.sh

set -euo pipefail

REPO_NAME="ai-agents-confluent-mcp"
ORG="intelium-labs"

echo "== 1. Inicializando git =="
git init
git add .

echo ""
echo "== 2. Conferência de segurança antes do commit =="
echo "Arquivos que serão commitados:"
git status --short

echo ""
echo "Checando se config-cloud.yaml está corretamente ignorado..."
if git check-ignore docker/config-cloud.yaml > /dev/null 2>&1; then
  echo "  OK -- docker/config-cloud.yaml está ignorado."
else
  echo "  AVISO: docker/config-cloud.yaml NÃO está sendo ignorado (ou não existe, o que também é ok)."
fi

echo ""
echo "Procurando credenciais óbvias nos arquivos staged..."
if git diff --cached --name-only | xargs grep -liE "api_key\"?\s*:\s*\"[a-zA-Z0-9]|api_secret\"?\s*:\s*\"[a-zA-Z0-9]" 2>/dev/null | grep -v "\.example"; then
  echo "  ATENÇÃO: possível credencial encontrada acima. Revise antes de continuar."
  exit 1
else
  echo "  OK -- nenhuma credencial óbvia encontrada."
fi

echo ""
read -p "Confirma o commit? (s/N) " confirm
if [[ "$confirm" != "s" && "$confirm" != "S" ]]; then
  echo "Abortado."
  exit 0
fi

echo ""
echo "== 3. Commit =="
if git diff --cached --quiet; then
  echo "Nada novo para commitar (working tree já está limpo). Seguindo para o push..."
else
  git commit -m "Add lab: AI Agents + Confluent MCP (IBM Bob)"
fi

echo ""
echo "== 4. Criando e enviando para o GitHub =="
if command -v gh &> /dev/null; then
  if git remote get-url origin &> /dev/null; then
    echo "Remote 'origin' já configurado ($(git remote get-url origin)) -- pulando criação, indo direto pro push."
    git branch -M main
    git push -u origin main
  else
    echo "gh CLI encontrado -- criando repositório e enviando..."
    if gh repo view "${ORG}/${REPO_NAME}" &> /dev/null; then
      echo "Repositório ${ORG}/${REPO_NAME} já existe no GitHub -- conectando e enviando..."
      git remote add origin "https://github.com/${ORG}/${REPO_NAME}.git"
      git branch -M main
      git push -u origin main
    else
      gh repo create "${ORG}/${REPO_NAME}" --public --source=. --push
    fi
  fi
else
  echo "gh CLI não encontrado. Crie o repositório manualmente em:"
  echo "  https://github.com/organizations/${ORG}/repositories/new"
  echo ""
  echo "Depois rode:"
  echo "  git remote add origin https://github.com/${ORG}/${REPO_NAME}.git"
  echo "  git branch -M main"
  echo "  git push -u origin main"
fi

echo ""
echo "Concluído."
