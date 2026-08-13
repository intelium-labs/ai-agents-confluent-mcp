# Imagem base do Kafka Connect (Confluent) com o conector Debezium para
# PostgreSQL pré-instalado via confluent-hub.
#
# Este serviço é OPCIONAL para o roteiro documentado em docs/demo-script.md:
# nenhum dos prompts testados depende de um connector local rodando. Ele está
# incluído no docker-compose.yml como um componente adicional do ambiente,
# útil se você quiser experimentar CDC de um Postgres local para o Kafka.

FROM confluentinc/cp-kafka-connect:7.6.1

RUN confluent-hub install --no-prompt debezium/debezium-connector-postgresql:latest
