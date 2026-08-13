# AI Agents + Confluent MCP

Conecte o **IBM Bob** ao Confluent Cloud e a um cluster Kafka local via linguagem natural, usando o [MCP server open-source da Confluent](https://github.com/confluentinc/mcp-confluent).

## Visão Geral

Este lab mostra como um agente de codificação com IDE (IBM Bob) opera um cluster Kafka -- criar tópicos, registrar schemas Avro, inspecionar consumer groups, consultar métricas -- inteiramente por linguagem natural, sem o operador precisar nomear ferramentas ou escrever comandos.

Cobre dois cenários:

1. **Local** -- cluster Kafka de 3 brokers (KRaft), Schema Registry, Kafka Connect e Flink rodando em Docker, com o MCP server também containerizado na mesma rede.
2. **Confluent Cloud** -- o mesmo agente conectado a um ambiente real de Cloud, com Kafka, Schema Registry, e opcionalmente Flink/Connect/Tableflow/Metrics/Billing.

### Arquitetura

```
                    ┌──────────────────────────┐
                    │        IBM Bob (IDE)       │
                    └────────────┬──────────────┘
                                 │  MCP (stdio / HTTP)
              ┌──────────────────┼──────────────────┐
              │                                      │
   ┌──────────▼──────────┐              ┌────────────▼────────────┐
   │  mcp-confluent       │              │  mcp-confluent            │
   │  (container, local)  │              │  (npx, host -> Cloud)     │
   │  HTTP :3001          │              │  stdio                    │
   └──────────┬────────────┘              └────────────┬────────────┘
              │ rede Docker interna                     │ HTTPS
   ┌──────────▼──────────────────────┐      ┌───────────▼───────────┐
   │  kafka1/2/3 (KRaft)              │      │  Confluent Cloud        │
   │  schema-registry                 │      │  Kafka + Schema Reg.    │
   │  kafka-connect (Debezium)        │      │  + Flink + Connect...   │
   │  flink (jobmanager/taskmanager)  │      │                          │
   │  kafka-ui :8080                  │      │                          │
   └───────────────────────────────────┘      └──────────────────────────┘
```

### Por que dois setups diferentes para MCP local x Cloud?

- **Local:** os brokers só anunciam hostnames internos da rede Docker (`kafka1:9092`, etc). Por isso o MCP server roda *dentro* do Docker Compose, na mesma rede -- rodar via `npx` no host não funciona, porque a metadata do broker aponta para hostnames que não resolvem fora do container.
- **Cloud:** o endpoint é público, então o MCP server roda direto no host via `npx`, sem Docker.

Os dois podem coexistir como servers MCP separados na mesma configuração do Bob.

## Início Rápido

### Pré-requisitos

- Docker e Docker Compose
- Node.js 22+ (para rodar o MCP server via `npx` no cenário Cloud)
- [IBM Bob](https://bob.ibm.com) instalado e com licença ativa
- Para o cenário Cloud: uma conta [Confluent Cloud](https://confluent.cloud) com um cluster e as API Keys necessárias (ver `docs/demo-script.md`)

### Cenário local

```bash
./scripts/start-cluster.sh
./scripts/verify-cluster.sh
```

Depois, registre o MCP server no Bob apontando para `http://127.0.0.1:3001/mcp` (transporte HTTP/Streamable-HTTP). Ver `docs/demo-script.md` para o passo a passo completo.

Para parar:
```bash
./scripts/stop-cluster.sh          # preserva dados
./scripts/stop-cluster.sh --clean  # apaga tudo
```

### Cenário Confluent Cloud

```bash
cp docker/config-cloud.yaml.example docker/config-cloud.yaml
# edite docker/config-cloud.yaml com suas credenciais (nunca commite este arquivo)

npx @confluentinc/mcp-confluent --config ./docker/config-cloud.yaml --list-tools
```

Depois, registre como um segundo server MCP no Bob, via `stdio` (ver `docs/demo-script.md`).

## Compatibilidade de Plataforma

**O `docker-compose.yml` funciona sem alterações em macOS (Intel e Apple Silicon), Linux e Windows.** As imagens usadas (`confluentinc/cp-kafka`, `confluentinc/cp-schema-registry`, `provectuslabs/kafka-ui`) publicam manifestos multi-arquitetura (`linux/amd64` e `linux/arm64`) — o Docker escolhe a variante certa automaticamente, independente do sistema operacional do host, porque containers sempre rodam Linux por baixo (via VM no macOS, via WSL2/Hyper-V no Windows, nativo no Linux).

Dois pontos de atenção que **não** são sobre a imagem, mas sobre o ambiente ao redor:

| Item | Observação |
|---|---|
| Scripts `.sh` | Não rodam nativamente no PowerShell/CMD do Windows -- use WSL2 ou Git Bash |
| `host.docker.internal` | Usado pelo `kafka-connect` para acessar um Postgres no host. A sintaxe `extra_hosts: - "host.docker.internal:host-gateway"` já usada neste projeto funciona nos 3 SOs (Docker Engine 20.10+) |
| Imagem Flink customizada | Buildada localmente a partir de um Dockerfile próprio -- se você trocar a imagem base, confirme que ela também publica `linux/arm64` antes de assumir compatibilidade com Apple Silicon |

## Estrutura do Projeto

```
ai-agents-confluent-mcp/
├── docker/
│   ├── docker-compose.yml         # Stack completo: Kafka, SR, Connect, Flink, Kafka UI, mcp-confluent
│   ├── mcp-confluent-config.yaml  # Config do MCP server para o cenário local (sem segredos)
│   ├── config-cloud.yaml.example  # Template para o cenário Confluent Cloud -- copie e preencha
│   ├── connect/
│   │   └── Dockerfile             # Kafka Connect + Debezium Postgres (opcional, não usado no roteiro documentado)
│   └── flink/
│       ├── Dockerfile             # Flink + conector Kafka (opcional, não usado no roteiro documentado)
│       └── sql/                   # Scripts Flink SQL (vazio por padrão)
├── scripts/
│   ├── start-cluster.sh
│   ├── stop-cluster.sh
│   └── verify-cluster.sh
├── docs/
│   └── demo-script.md             # Roteiro completo: setup, prompts testados, troubleshooting real
├── .github/
│   └── ISSUE_TEMPLATE/
├── .gitignore
├── LICENSE
└── README.md
```

## O que está documentado em `docs/demo-script.md`

- Setup completo do MCP server para os dois cenários (local containerizado e Confluent Cloud), incluindo o formato de autenticação correto (`auth: { type: api_key, key, secret }`)
- Prompts de demonstração testados para cada cenário: listar/criar tópicos, registrar schema Avro a partir de descrição em linguagem natural, inspecionar consumer group lag, cruzar tópicos sem schema, consultar métricas, listar connectors e compute pools de Flink
- Notas de segurança para uso em produção
- Tabela de troubleshooting com as causas mais comuns de erro e como resolver

## Troubleshooting Rápido

Ver a tabela completa em `docs/demo-script.md`. Os mais comuns:

| Sintoma | Causa | Solução |
|---|---|---|
| Container `mcp-confluent` reiniciando em loop | Kafka ainda elegendo quorum KRaft | Aguardar ~30-60s |
| `curl` retorna `000` na porta do MCP server | Server bindado em `127.0.0.1` dentro do container | `server.http.host: "0.0.0.0"` no config |
| `fetch failed` no cliente MCP (macOS) | `localhost` resolvendo para IPv6 sem o Docker expor lá | Usar `127.0.0.1` em vez de `localhost` na URL |
| `Unrecognized keys: api_key, api_secret` | Credenciais soltas, sem sub-bloco `auth` | Envolver em `auth: { type: api_key, key, secret }` |

## Licença

MIT
