# Adds optional jars from the Flink distribution to the image. Uncomment what you need, then: docker build -t my-flink .

# download and verify the distribution, only the jars copied below get into your image
FROM debian:trixie-slim AS flink
ARG FLINK_VERSION=1.20.6
# full fingerprint of the release manager who signed this version
ARG FLINK_GPG_KEY=DD8E6D700C7B5D22CEF711C557DD44DE3590F304
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl gpg
WORKDIR /opt/flink
RUN set -eu; \
  url=https://archive.apache.org/dist/flink/flink-$FLINK_VERSION/flink-$FLINK_VERSION-bin-scala_2.12.tgz; \
  curl -fsSL -o /tmp/flink.tgz "$url"; \
  curl -fsSL -o /tmp/flink.asc "$url.asc"; \
  curl -fsSL -o /tmp/KEYS https://downloads.apache.org/flink/KEYS; \
  gpg --batch --quiet --import /tmp/KEYS || true; \
  gpg --batch --status-fd 1 --verify /tmp/flink.asc /tmp/flink.tgz > /tmp/status; \
  grep -E "^\[GNUPG:\] VALIDSIG .*$FLINK_GPG_KEY" /tmp/status; \
  tar -xf /tmp/flink.tgz --strip-components=1; \
  rm /tmp/flink.tgz

FROM michalklempa/flink:1.20.6-java11.0.33.1_1-01

# File systems, each one needs its own directory in plugins/
COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-s3-fs-hadoop-1.20.6.jar plugins/s3-fs-hadoop/
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-s3-fs-presto-1.20.6.jar plugins/s3-fs-presto/
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-gs-fs-hadoop-1.20.6.jar plugins/gs-fs-hadoop/
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-azure-fs-hadoop-1.20.6.jar plugins/azure-fs-hadoop/
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-oss-fs-hadoop-1.20.6.jar plugins/oss-fs-hadoop/

# Libraries. Not needed here when your job's jar already contains them
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-state-processor-api-1.20.6.jar lib/
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-cep-scala_2.12-1.20.6.jar lib/
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-queryable-state-runtime-1.20.6.jar lib/

# TLS with OpenSSL, which has to be installed too
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-shaded-netty-tcnative-dynamic-2.0.59.Final-17.0.jar lib/

# SQL client and SQL gateway: uncomment all three, the client does not start without flink-python
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-sql-client-1.20.6.jar opt/
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-sql-gateway-1.20.6.jar opt/
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-python-1.20.6.jar opt/

# Only for jobs that use internals of the SQL planner: replaces the default planner, both together do not work
# RUN rm lib/flink-table-planner-loader-1.20.6.jar
# COPY --from=flink --chown=9999:9999 /opt/flink/opt/flink-table-planner_2.12-1.20.6.jar lib/
