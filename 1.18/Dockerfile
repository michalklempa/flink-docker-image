# Apache Flink 1.18 on Debian stable with Java 11 or 17 (--build-arg JAVA_VERSION=17). No entrypoint script: run Flink's own scripts as the command.

ARG JAVA_VERSION=11
FROM eclipse-temurin:$JAVA_VERSION-jre AS java

FROM debian:trixie-slim AS flink
ARG FLINK_VERSION=1.18.1
# full fingerprint of the release manager who signed this version
ARG FLINK_GPG_KEY=96AE0E32CBE6E0753CE6DF6CB078D1D3253A8D82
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
# the distribution listens on localhost only, which is unreachable from outside of a container
RUN sed -i \
  -e 's/^\(rest.address\|rest.bind-address\|jobmanager.bind-host\|taskmanager.bind-host\): localhost/\1: 0.0.0.0/' \
  -e '/^taskmanager.host: localhost/d' conf/flink-conf.yaml
# Flink loads nothing from opt/, optional-jars/ adds single jars where they are loaded. Scripts expect the directory to exist
RUN rm -r opt && mkdir opt

FROM debian:trixie-slim
# perl and sqlite are removed: Flink does not use them, and Debian has no fixes for their known vulnerabilities
# jemalloc: with glibc malloc, the memory of long running TaskManagers with RocksDB keeps growing
RUN apt-get update \
  && apt-get install -y --no-install-recommends libjemalloc2 \
  && rm -rf /var/lib/apt/lists/* \
  && groupadd --system --gid 9999 flink \
  && useradd --system --uid 9999 --gid flink --home-dir /opt/flink flink \
  && dpkg --purge --force-depends --force-remove-essential perl-base libsqlite3-0
ENV LD_PRELOAD=libjemalloc.so.2 \
    JAVA_HOME=/opt/java/openjdk \
    FLINK_HOME=/opt/flink \
    LANG=C.UTF-8 \
    PATH=/opt/flink/bin:/opt/java/openjdk/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
COPY --from=java /opt/java/openjdk /opt/java/openjdk
COPY --from=flink --chown=9999:9999 /opt/flink /opt/flink
WORKDIR /opt/flink
# never root, so there is nothing to drop and no gosu; numeric so that Kubernetes can check runAsNonRoot
USER 9999:9999
EXPOSE 6123 8081
CMD ["bash"]
