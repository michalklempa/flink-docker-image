# Example: enable optional jars. Flink does not load anything from opt/ until it is linked into plugins/ or lib/.
# Uncomment the lines you need.
FROM michalklempa/flink:1.18.1

# File systems go to plugins/, each into its own directory
RUN mkdir plugins/s3-fs-hadoop && ln -s /opt/flink/opt/flink-s3-fs-hadoop-1.18.1.jar plugins/s3-fs-hadoop/
# RUN mkdir plugins/s3-fs-presto && ln -s /opt/flink/opt/flink-s3-fs-presto-1.18.1.jar plugins/s3-fs-presto/
# RUN mkdir plugins/gs-fs-hadoop && ln -s /opt/flink/opt/flink-gs-fs-hadoop-1.18.1.jar plugins/gs-fs-hadoop/
# RUN mkdir plugins/azure-fs-hadoop && ln -s /opt/flink/opt/flink-azure-fs-hadoop-1.18.1.jar plugins/azure-fs-hadoop/
# RUN mkdir plugins/oss-fs-hadoop && ln -s /opt/flink/opt/flink-oss-fs-hadoop-1.18.1.jar plugins/oss-fs-hadoop/

# Libraries go to lib/. Not needed here when the jar of your job already contains them
# RUN ln -s /opt/flink/opt/flink-state-processor-api-1.18.1.jar lib/
# RUN ln -s /opt/flink/opt/flink-cep-scala_2.12-1.18.1.jar lib/

# Queryable state
# RUN ln -s /opt/flink/opt/flink-queryable-state-runtime-1.18.1.jar lib/

# TLS with OpenSSL (security.ssl.provider: OPENSSL). Also needs the OpenSSL and APR libraries of the system
# RUN ln -s /opt/flink/opt/flink-shaded-netty-tcnative-dynamic-2.0.59.Final-17.0.jar lib/

# Only for jobs that use internals of the SQL planner. Replaces the default planner, SQL jobs fail with both in lib/
# RUN rm lib/flink-table-planner-loader-1.18.1.jar && ln -s /opt/flink/opt/flink-table-planner_2.12-1.18.1.jar lib/

# Nothing to do for flink-sql-client, flink-sql-gateway and flink-python: the scripts in bin/ find them in opt/

# Your job
# COPY job.jar usrlib/
