#!/usr/bin/env bash
# Smoke test: ./test.sh IMAGE   starts a JobManager and a TaskManager and runs a SQL job with RocksDB state on them
set -euo pipefail
image=$1
id=flink-test-$$
# --network host only: both processes talk over localhost
# --add-host: Flink looks up its own hostname, which has to work without DNS too
# --memory: a runaway process dies alone instead of taking the machine down
opts=(--network host --add-host "$(docker info -f '{{.Name}}'):127.0.0.1" --memory 2g -e "NO_PROXY=*")
trap 'docker rm -f $id-jm $id-tm >/dev/null 2>&1' EXIT

test "$(docker run --rm "$image" id -u)" = 9999
docker run --rm "$image" java -version 2>&1 | grep 'openjdk version'
docker run -d --name $id-jm "${opts[@]}" "$image" jobmanager.sh start-foreground -D jobmanager.rpc.address=localhost >/dev/null
docker run -d --name $id-tm "${opts[@]}" "$image" taskmanager.sh start-foreground \
  -D jobmanager.rpc.address=localhost -D taskmanager.host=localhost >/dev/null

for _ in $(seq 60); do
  docker logs $id-jm 2>&1 | grep 'Registering TaskManager' >/dev/null && break
  test "$(docker inspect -f '{{.State.Running}}' $id-jm $id-tm | sort -u)" = true || break # one of them died
  sleep 1
done
docker logs $id-jm 2>&1 | grep 'Registering TaskManager' >/dev/null || { docker logs --tail 20 $id-jm; docker logs --tail 20 $id-tm; exit 1; }

docker exec $id-tm sh -c 'grep -q libjemalloc /proc/1/maps' && echo "jemalloc loaded"
docker exec -i $id-jm sh -c 'cat > /tmp/job.sql && sql-client.sh -f /tmp/job.sql' >/dev/null <<'SQL'
SET 'table.dml-sync' = 'true';
SET 'state.backend.type' = 'rocksdb';
SET 'state.checkpoints.dir' = 'file:///tmp/checkpoints';
SET 'execution.checkpointing.interval' = '1s';
CREATE TABLE numbers (n INT) WITH ('connector' = 'datagen', 'number-of-rows' = '5000', 'rows-per-second' = '1000', 'fields.n.min' = '1', 'fields.n.max' = '100');
CREATE TABLE counts (n INT, c BIGINT) WITH ('connector' = 'blackhole');
INSERT INTO counts SELECT n, COUNT(*) FROM numbers GROUP BY n;
SQL
docker exec $id-jm flink list -a 2>/dev/null | grep -o '(FINISHED)' || { docker logs --tail 30 $id-jm; exit 1; }
docker logs $id-tm 2>&1 | grep -i rocksdb >/dev/null && echo "RocksDB used"
docker logs $id-jm 2>&1 | grep 'Completed checkpoint' >/dev/null && echo "checkpoint completed"
docker stop -t 20 $id-tm $id-jm >/dev/null
echo "exit codes after stop: $(docker inspect -f '{{.State.ExitCode}}' $id-jm $id-tm | tr '\n' ' ')"
echo OK
