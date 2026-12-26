# flink-docker-image

A simpler Docker image of [Apache Flink](https://flink.apache.org/): the Flink distribution on Debian stable, without an entrypoint
script and without the optional jars. Community image, not affiliated with the Apache Software Foundation.

One directory per Flink version, each with its own plain `Dockerfile`:

| Directory | Flink  | Java (Temurin)   | OS                 |
| --------- | ------ | ---------------- | ------------------ |
| `1.18/`   | 1.18.1 | 11 (default), 17 | Debian 13 (trixie) |

| Tag                         | Image                                                                                   |
| --------------------------- | --------------------------------------------------------------------------------------- |
| `1.18.1-java11.0.33.1_1-01` | exactly this Flink, [Temurin](https://hub.docker.com/_/eclipse-temurin) and revision of this image, never changes |
| `1.18.1-java11`, `1.18.1`   | the newest Java 11, recommended by Flink                                                |
| `1.18.1-java17`             | the newest Java 17, experimental support in Flink 1.18                                  |

```bash
docker build -t michalklempa/flink:1.18.1 1.18
docker build -t michalklempa/flink:1.18.1-java17 --build-arg JAVA_VERSION=17 1.18
./test.sh michalklempa/flink:1.18.1
```

## Differences from the official image

- **No entrypoint.** You say what to run, with Flink's own scripts. The default command is `bash`.
- **No optional jars.** `opt/` is empty, see below. So there is no SQL client, SQL gateway or Python support.
- **Never root.** The image runs as uid 9999, so it needs no `gosu`.
- **No configuration through environment variables** (`FLINK_PROPERTIES`, `ENABLE_BUILT_IN_PLUGINS`, ...). Use `-D` options or mount `conf/`.
- jemalloc is on by default, turn it off with `-e LD_PRELOAD=`.

## Commands

| Process                      | Command                                                             |
| ---------------------------- | ------------------------------------------------------------------- |
| JobManager (session cluster) | `jobmanager.sh start-foreground -D jobmanager.rpc.address=<host>`   |
| JobManager (one job)         | `standalone-job.sh start-foreground --job-classname <class> -D ...` |
| TaskManager                  | `taskmanager.sh start-foreground -D jobmanager.rpc.address=<host>`  |
| History server               | `historyserver.sh start-foreground`                                 |

## Flink Kubernetes Operator

Works in native mode, which is the default. Flink starts the container with an entrypoint followed by `bash -c "<command>"`, so tell
it to use `env` instead of the script this image does not have:

```yaml
spec:
  flinkConfiguration:
    kubernetes.entry.path: /usr/bin/env
```

The operator's `mode: standalone` does not work: it passes arguments that only the official entrypoint script understands.

## Optional jars

Flink loads `lib/` and `plugins/`. It does not load the jars in `opt/` of the distribution, so they are not in this image.
`1.18/optional-jars/Dockerfile` adds the ones you need where Flink loads them. It lists all of them, uncomment your lines (S3 is on as
an example). The build downloads the distribution, checks its signature and copies only your jars out of it.

```bash
docker build -t my-flink 1.18/optional-jars
```

## Releasing

`1.18/java11.env` and `1.18/java17.env` hold the versions of the images: Flink, Java (the tag of the `eclipse-temurin` image without
`-jre`) and our own revision. The revision starts at `01`, raise it to release a fix of this repository or newer Debian packages.

GitHub Actions builds and tests all images on every push to `main`. It publishes an image to Docker Hub when its version is not there yet,
so published versions never change. The repository needs the secrets `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN`.

## License

[Apache License 2.0](LICENSE)
