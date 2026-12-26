#!/usr/bin/env bash
# The jars from opt/ of the Flink distribution, which are not in the image. Uncomment what you need, then:
#   ./download.sh && docker build -t my-flink .
# target/ gets the layout of /opt/flink; the Dockerfile adds its files to the image and replaces nothing.
set -euo pipefail
cd "$(dirname "$0")"
rm -rf target

# get GROUP:ARTIFACT:VERSION DIRECTORY   (--strict-checksums: fail when a download is damaged)
get() {
  mvn --batch-mode --strict-checksums org.apache.maven.plugins:maven-dependency-plugin:3.8.1:copy \
    -Dartifact="$1" -DoutputDirectory="$PWD/target/$2"
}

# File systems. Each one needs its own directory in plugins/
get org.apache.flink:flink-s3-fs-hadoop:1.18.1 plugins/s3-fs-hadoop       # s3://, s3a://   31 MB
# get org.apache.flink:flink-s3-fs-presto:1.18.1 plugins/s3-fs-presto     # s3://, s3p://   97 MB
# get org.apache.flink:flink-gs-fs-hadoop:1.18.1 plugins/gs-fs-hadoop     # gs://           66 MB
# get org.apache.flink:flink-azure-fs-hadoop:1.18.1 plugins/azure-fs-hadoop # abfs://, wasb:// 27 MB
# get org.apache.flink:flink-oss-fs-hadoop:1.18.1 plugins/oss-fs-hadoop   # oss://          26 MB

# Libraries. Not needed here when your job's jar already contains them
# get org.apache.flink:flink-state-processor-api:1.18.1 lib               # read and write savepoints
# get org.apache.flink:flink-cep-scala_2.12:1.18.1 lib                    # pattern matching, Scala API
# get org.apache.flink:flink-queryable-state-runtime:1.18.1 lib           # queryable state, deprecated
# get org.apache.flink:flink-shaded-netty-tcnative-dynamic:2.0.59.Final-17.0 lib # TLS with OpenSSL, which has to be installed too

# SQL client and SQL gateway (bin/sql-client.sh, bin/sql-gateway.sh): uncomment all three, the client does not start without flink-python
# get org.apache.flink:flink-sql-client:1.18.1 opt
# get org.apache.flink:flink-sql-gateway:1.18.1 opt
# get org.apache.flink:flink-python:1.18.1 opt                             # 33 MB

# Not possible with this script:
# - Python jobs: need opt/python/ and an installed Python besides flink-python
# - flink-table-planner_2.12: has to replace flink-table-planner-loader in lib/, both together do not work
