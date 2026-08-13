# Imagem base do Apache Flink com o conector Kafka adicionado, para permitir
# ler/escrever tópicos Kafka a partir de Flink SQL.
#
# Este serviço é OPCIONAL para o roteiro documentado em docs/demo-script.md:
# as tools de Flink usadas no roteiro (list-compute-pools, etc.) rodam contra
# Confluent Cloud, não contra este Flink local. Este serviço está incluído
# como um componente adicional do ambiente, útil para experimentar Flink SQL
# diretamente sobre o cluster Kafka local.

FROM flink:1.19-scala_2.12-java11

RUN wget -P /opt/flink/lib/ \
    https://repo1.maven.org/maven2/org/apache/flink/flink-sql-connector-kafka/3.1.0-1.18/flink-sql-connector-kafka-3.1.0-1.18.jar
