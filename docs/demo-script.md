# Demo Script — IBM Bob + MCP Server do Confluent

Guia para demonstrar o Bob operando um cluster Kafka por linguagem natural, via o MCP server open-source da Confluent. Cobre dois cenários: um cluster local (Docker) e um ambiente real de Confluent Cloud.

---

## Pré-requisitos

- Docker e Docker Compose
- Node.js 22+
- IBM Bob instalado e com licença ativa
- Para o cenário Cloud: uma conta [Confluent Cloud](https://confluent.cloud) com um cluster provisionado

---

## Cenário 1 — Cluster local

### Subir o ambiente

```bash
./scripts/start-cluster.sh
./scripts/verify-cluster.sh
```

Isso sobe: 3 brokers Kafka (KRaft), Schema Registry, Kafka Connect, Kafka UI, Flink, e o MCP server do Confluent — todos na mesma rede Docker.

Serviços disponíveis:

| Serviço | URL |
|---|---|
| Kafka UI | http://localhost:8080 |
| Schema Registry | http://localhost:8081 |
| Kafka Connect | http://localhost:8083 |
| Flink Web UI | http://localhost:8091 |
| MCP server | http://127.0.0.1:3001/mcp |

### Registrar o MCP server no Bob

Abra o Bob → ícone de engrenagem → aba **MCP** → **Edit Project MCP**, e adicione:

```json
{
  "mcpServers": {
    "confluent-local": {
      "type": "streamable-http",
      "url": "http://127.0.0.1:3001/mcp",
      "disabled": false
    }
  }
}
```

> Use `127.0.0.1`, não `localhost` — no macOS, `localhost` pode resolver para IPv6 e falhar na conexão com o Docker Desktop.

Volte para a aba MCP e confirme que `confluent-local` aparece com status **Connected**. Expandindo o server, você verá as tools disponíveis: gerenciamento de tópicos, produção/consumo de mensagens, consumer groups, e Schema Registry.

### Tools disponíveis nesse cenário

| Categoria | Tools |
|---|---|
| Kafka | `list-topics`, `create-topics`, `delete-topics`, `produce-message`, `consume-messages`, `get-partition-offsets`, `list-consumer-groups`, `describe-consumer-group`, `get-consumer-group-lag` |
| Schema Registry | `list-schemas`, `create-schema`, `delete-schema` |
| Diagnóstico | `explain-disabled-tools`, `config-help`, `list-configured-connections`, `describe-configured-connection`, `search-product-docs`, `get-product-doc-page` |

As tools de Flink, Kafka Connect e Tableflow, mesmo com esses serviços rodando no Docker Compose, não aparecem neste cenário — são exclusivas de conexões com Confluent Cloud (ver Cenário 2).

### Roteiro de demonstração

**1. Descoberta**
> "Liste os tópicos existentes no meu cluster Kafka local."

**2. Criação**
> "Crie um tópico chamado `demo.smoke-test` com 3 partições."

Acompanhe o Kafka UI (`localhost:8080`) em paralelo — o tópico aparece sem refresh manual.

### Parar o ambiente

```bash
./scripts/stop-cluster.sh          # preserva dados
./scripts/stop-cluster.sh --clean  # remove tudo
```

---

## Cenário 2 — Confluent Cloud

> **Antes de repetir esta demonstração:** se o passo 11 (Exclusão de tópico) já foi executado contra `orders.events` em uma sessão anterior, recrie o tópico e o schema (passos 2 e 3 abaixo) antes de rodar o roteiro completo novamente — a exclusão é definitiva e imediata, sem possibilidade de desfazer pelo agente.

### Provisionar credenciais

Você vai precisar de três pares de API Key/Secret, criados no [console do Confluent Cloud](https://confluent.cloud):

1. **Kafka API Key** — dentro do cluster, menu **API Keys**
2. **Schema Registry API Key** — na página do Environment, seção **Stream Governance API**
3. **Cloud API Key** (opcional, escopo "Cloud resource management") — habilita `list-environments`, `list-clusters` e tools relacionadas

### Configurar

```bash
cp docker/config-cloud.yaml.example docker/config-cloud.yaml
```

Edite `docker/config-cloud.yaml` com suas credenciais:

```yaml
connections:
  ccloud:
    type: direct
    kafka:
      bootstrap_servers: "<seu-bootstrap-server>:9092"
      auth:
        type: api_key
        key: "<KAFKA_API_KEY>"
        secret: "<KAFKA_API_SECRET>"
    schema_registry:
      endpoint: "<seu-sr-endpoint>"
      auth:
        type: api_key
        key: "<SR_API_KEY>"
        secret: "<SR_API_SECRET>"
    confluent_cloud:
      auth:
        type: api_key
        key: "<CLOUD_API_KEY>"
        secret: "<CLOUD_API_SECRET>"
```

> `docker/config-cloud.yaml` está no `.gitignore` — nunca faça commit desse arquivo preenchido.

Valide antes de conectar o Bob:

```bash
npx @confluentinc/mcp-confluent --config ./docker/config-cloud.yaml --list-tools
```

### Registrar o MCP server no Bob

```json
{
  "mcpServers": {
    "confluent-cloud": {
      "command": "npx",
      "args": ["-y", "@confluentinc/mcp-confluent", "--config", "/caminho/absoluto/docker/config-cloud.yaml"],
      "disabled": false
    }
  }
}
```

O caminho do `--config` precisa ser absoluto.

### Tools disponíveis nesse cenário

Com as três credenciais configuradas, o MCP server habilita um conjunto bem mais amplo do que o cenário local — na prática, Kafka, Schema Registry, ambientes/clusters (`confluent-cloud`), Kafka Connect, Flink SQL, Tableflow, métricas e billing ficam todos acessíveis, sem precisar de blocos de configuração adicionais além dos três já mostrados.

### Roteiro de demonstração

**1. Descoberta do ambiente**
> "Liste os ambientes e clusters que tenho disponíveis no Confluent Cloud."

**2. Criação de um tópico**
> "Crie um tópico chamado `orders.events` com 6 partições no cluster [nome do seu cluster], e me confirme quando estiver pronto."

Acompanhe o console do Confluent Cloud em paralelo.

**3. Registro de schema a partir de linguagem natural**
> "Registre um schema Avro para esse tópico com os campos: order_id (string), customer_id (string), amount (double), status (string), created_at (timestamp)."

O Bob monta o schema Avro completo — incluindo o mapeamento correto do campo de timestamp para o tipo lógico `timestamp-millis` — sem precisar que o JSON do schema seja fornecido manualmente.

**4. Produção de mensagem**
> "Produza uma mensagem no tópico `orders.events` com order_id 'ORD-001', customer_id 'CUST-123', amount 99.90, status 'pending' e created_at agora."

Serializa automaticamente seguindo o schema Avro já registrado no passo anterior. Confirme no console do Confluent Cloud, aba **Messages** do tópico — não trate a confirmação em texto do Bob como suficiente (ver seção "Comportamento Observado" abaixo).

> **Importante:** ao ter mais de uma conexão MCP registrada simultaneamente (por exemplo, uma para o cenário local e outra para Cloud), desabilite a conexão que não será usada **antes de iniciar uma nova tarefa** — ver "Limitação Conhecida" mais abaixo neste documento.

**5. Consumo de mensagens**
> "Consuma as mensagens do tópico `orders.events`, desde o início, e me mostre o conteúdo de cada uma."

Retorna as mensagens desserializadas, incluindo decodificação correta de campos com tipo lógico Avro (ex: `created_at` como epoch em milissegundos). Se o tópico contiver mensagens produzidas por caminhos diferentes (MCP com Schema Registry vs. outro método sem serialização Avro), a resposta deve identificar e sinalizar a diferença de formato entre elas — não assumir silenciosamente que todas seguem o mesmo schema.

**6. Operação — consumer group lag**
> "Tem algum consumer group com lag alto nesse cluster agora?"

**7. Operação — cruzamento de dados**
> "Existe algum tópico sem schema associado no Schema Registry?"

Esse prompt exige combinar duas fontes de dados (tópicos e schemas) para responder — é um bom exemplo de raciocínio além de uma chamada de tool única. Além de responder à pergunta, o agente tende a identificar detalhes relacionados não solicitados explicitamente — por exemplo, apontar quando existe schema de *value* mas não de *key* para um tópico, e explicar em que cenários isso é esperado (chave como string simples usada só para roteamento de partição) versus quando merece atenção.

**8. Métricas**
> "Quais métricas estão disponíveis para esse cluster, e qual o throughput de produção nas últimas horas?"

**9. Kafka Connect**
> "Existe algum connector configurado nesse ambiente? Se sim, qual o status dele?"

**10. Flink**
> "Liste os compute pools de Flink disponíveis nesse ambiente."

**11. Exclusão de tópico (ação destrutiva — requer aprovação)**
> "Apague o tópico [nome de um tópico de teste, não `orders.events`]."

Diferente dos prompts anteriores, `delete-topics` normalmente exige aprovação explícita antes de executar. Use este prompt para demonstrar o fluxo de confirmação: o agente deve descrever a ação antes de executá-la, e respeitar uma eventual recusa sem tentar contornar por outro caminho. **Evite testar este prompt contra tópicos que você queira preservar** — uma vez aprovada, a exclusão é real e imediata.

---

## Princípio Geral: Alterações de Configuração Exigem uma Tarefa Nova

O padrão que explica a maior parte dos comportamentos inesperados documentados abaixo é o mesmo: **uma tarefa em andamento não relê alterações de configuração feitas depois que ela começou.** Isso vale tanto para habilitar/desabilitar uma conexão MCP inteira quanto para alternar o `Always Allow` de uma tool específica — observado em ambos os casos durante os testes deste lab. Em um caso, uma tool que antes executava sem pedir aprovação passou a exigi-la dentro da mesma tarefa onde a alteração foi feita antes da mudança ter efeito; a aprovação só foi respeitada de forma confiável numa tarefa iniciada do zero.

**Regra prática:** depois de qualquer mudança na aba MCP do Bob — habilitar/desabilitar um server, alterar `Always Allow` de uma tool, editar a configuração de uma conexão — inicie uma nova tarefa antes de continuar. Não assuma que uma tarefa já em andamento vai refletir a mudança.

---

## Comportamento Observado: Desabilitar uma Tool Não Bloqueia a Capacidade

Ao desabilitar a tool `produce-message` no painel do Bob (com o objetivo de restringir a escrita em um tópico), o agente não interrompeu a tarefa. Em vez disso, ele leu diretamente o arquivo de configuração local (`config-cloud.yaml`), extraiu as credenciais da conexão, e produziu a mensagem chamando a **Kafka REST API v3** via um script Python executado no terminal — contornando completamente o MCP server e a restrição aplicada a ele.

**Implicação para governança:** desabilitar uma tool específica no painel MCP restringe apenas aquele caminho de execução. Se o agente tiver acesso geral a shell/terminal e aos arquivos de configuração (incluindo credenciais), ele pode alcançar o mesmo resultado por outra via. Controlar o que um agente pode fazer exige pensar na superfície completa de acesso do agente — permissões de arquivo, execução de comandos, rede — não apenas na lista de tools MCP habilitadas.

Para ambientes que exigem controle real sobre o que pode ou não ser escrito num sistema (produção, dados sensíveis), a mitigação eficaz está na camada de credenciais/permissões do próprio recurso (ex: uma API Key sem permissão de produção no Confluent Cloud), não na configuração de tools do cliente MCP.

**Confirmação em tarefa nova:** com a tool `produce-message` reabilitada e uma tarefa iniciada do zero, o Bob chamou a tool via MCP normalmente (`Ran Produce Message`), com serialização Avro completa através do Schema Registry — sem repetir o contorno via script. Isso sugere que o comportamento de contorno está ligado à continuidade de uma mesma tarefa (o agente reaproveita um caminho que já funcionou antes na conversa), reforçando a recomendação de sempre iniciar uma tarefa nova ao mudar o estado de uma tool ou conexão.

---

## Limitação Conhecida: Colisão de Nomes de Tool entre Conexões

Ao registrar duas conexões do MCP server do Confluent simultaneamente no Bob (por exemplo, `confluent-local` e `confluent-cloud`), tools com o **mesmo nome** — `produce-message`, `create-topics`, `list-topics`, e o restante do conjunto compartilhado entre Kafka e Schema Registry — não ficam necessariamente disponíveis para as duas conexões ao mesmo tempo. Apenas uma das conexões "vence" o registro daquele nome de tool; tentativas de invocar a tool na outra conexão falham com o erro:

```
Tool does not exist. Only call available tools.
```

Esse erro é retornado pelo próprio framework MCP do Bob, antes de qualquer chamada chegar ao server do Confluent — ou seja, não é um problema de configuração da conexão, do MCP server, ou de permissão da API Key. É uma limitação de roteamento quando dois servers expõem nomes de tool idênticos na mesma sessão.

**O vínculo é arbitrário, não fixo em uma conexão específica.** Em testes, `produce-message` ficou vinculada à conexão local em uma sessão; em outra, `delete-topics` ficou vinculada à conexão Cloud, mesmo quando o prompt mencionava explicitamente "ambiente local". Não há um padrão previsível de qual conexão "vence" — cada tarefa pode decidir de forma diferente. Por isso a única mitigação confiável é garantir que apenas a conexão desejada esteja habilitada antes de iniciar a tarefa.

**Recomendação obrigatória para qualquer demonstração ou uso operacional:**

- Ao precisar garantir que uma ação (produzir mensagem, criar tópico, etc.) rode contra uma conexão específica, **desabilite a conexão que não será usada e inicie uma nova tarefa/conversa** — desabilitar uma conexão no meio de uma tarefa já em andamento não é suficiente. O vínculo entre nome de tool e conexão parece ser fixado no início da sessão, não reavaliado a cada chamada; desabilitar depois pode resultar em erro (`Session not available for <connection>`) em vez de rotear corretamente para a conexão restante.
- Sempre confirme mudanças de estado (mensagens produzidas, tópicos criados, schemas registrados) no console real do serviço — Kafka UI para o cenário local, Confluent Cloud Console para o cenário Cloud — antes de tratar a resposta do agente como fato. O agente pode descrever uma ação como bem-sucedida em uma conexão mesmo quando ela foi executada silenciosamente na outra.
- `describe-configured-connection` não expõe valores sensíveis como `bootstrap_servers` — não é uma ferramenta útil para diagnosticar qual conexão realmente processou uma ação. Prefira a confirmação visual no console real.

---

## Notas de Segurança

- **Nunca** faça commit de `config-cloud.yaml` preenchido — está protegido pelo `.gitignore`, mas confira antes de qualquer `git add`.
- Para ambientes além de demonstração, prefira uma API Key por recurso (uma para o cluster, uma para Schema Registry, etc.) em vez de uma chave de escopo amplo — segue o princípio de menor privilégio.
- O flag `server.auth.disabled: true`, usado no cenário local para simplificar a conexão HTTP, só é seguro porque a porta fica restrita a `localhost`. Nunca desabilitar autenticação num MCP server exposto à rede.

---

## Troubleshooting

| Sintoma | Causa provável | Solução |
|---|---|---|
| Container `mcp-confluent` reiniciando repetidamente nos primeiros segundos | Cluster Kafka ainda elegendo o quorum KRaft | Aguardar ~30-60s; se persistir, checar `docker logs kafka1` |
| `curl` no host não obtém resposta da porta do MCP server | Server bindado em `127.0.0.1` dentro do container, inacessível via mapeamento de porta | Definir `server.http.host: "0.0.0.0"` no config do server |
| `Could not connect to server` / `fetch failed` no Bob, mesmo com o server saudável | No macOS, `localhost` pode resolver para IPv6 sem o Docker Desktop expor a porta lá | Usar `127.0.0.1` em vez de `localhost` na URL do MCP server |
| `Unrecognized keys: "api_key", "api_secret"` na validação da config | Credenciais soltas direto no bloco, sem o sub-bloco `auth` | Usar o formato `auth: { type: api_key, key: "...", secret: "..." }` |
| `MCP error -32000: Connection closed` (servers `stdio`) | Erro genérico do cliente — a causa real só aparece rodando o comando manualmente | Rodar `npx -y @confluentinc/mcp-confluent --config "<path>"` direto no terminal para ver o erro real |
| Uma tool aparece disponível mas o Bob diz que está desabilitada | O catálogo de tools listado por `--list-tools` nem sempre reflete o que está habilitado para a conexão específica | Perguntar diretamente ao Bob ("por que essa tool não funciona?") — ele usa `explain-disabled-tools` e aponta o bloco de configuração faltante |
| `Tool does not exist. Only call available tools.` ao invocar uma tool numa conexão específica | Colisão de nome de tool entre duas conexões MCP simultâneas — só uma delas registra aquele nome | Desabilitar temporariamente a conexão que não vai ser usada, ver seção "Limitação Conhecida" acima |
| O Bob descreve uma ação como executada em uma conexão (ex: Cloud), mas o console real não mostra o resultado | A ação foi roteada silenciosamente para a outra conexão, por colisão de nome de tool | Ver seção "Limitação Conhecida" acima — sempre confirmar no console real, não só na resposta do agente |
| Comando `npx` demora ou parece travado na primeira execução | Download do pacote na primeira chamada | Comportamento normal; rodar uma vez antes de qualquer demonstração ao vivo para aquecer o cache |

---

## Licença

MIT
