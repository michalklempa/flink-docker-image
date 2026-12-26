#!/usr/bin/env bash
# Smoke test: ./test.sh IMAGE   starts a JobManager and a TaskManager and runs a SQL job and a job with RocksDB state on them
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
docker exec $id-jm flink run examples/table/WordCountSQLExample.jar 2>/dev/null | grep -E 'Hello \| +3 ' >/dev/null
echo "SQL job returned the right result"

docker exec $id-jm flink run -d -Dstate.backend.type=rocksdb -Dstate.checkpoints.dir=file:///tmp/checkpoints \
  -Dexecution.checkpointing.snapshot-compression=true examples/streaming/StateMachineExample.jar >/dev/null
for _ in $(seq 30); do
  docker logs $id-jm 2>&1 | grep 'Completed checkpoint' >/dev/null && break
  sleep 1
done
docker logs $id-jm 2>&1 | grep 'Completed checkpoint' >/dev/null || { docker logs --tail 30 $id-jm; exit 1; }
docker logs $id-tm 2>&1 | grep -i rocksdb >/dev/null && echo "streaming job with RocksDB completed a checkpoint"
docker stop -t 20 $id-tm $id-jm >/dev/null
echo "exit codes after stop: $(docker inspect -f '{{.State.ExitCode}}' $id-jm $id-tm | tr '\n' ' ')"
echo OK
