# flink-docker-image

A simpler Docker image of [Apache Flink](https://flink.apache.org/): the Flink distribution on Debian stable, without an entrypoint
script and without the optional jars. Community image, not affiliated with the Apache Software Foundation.

One directory per Flink version, each with its own plain `Dockerfile`:

| Directory | Flink  | Java (Temurin)   | OS                 |
| --------- | ------ | ---------------- | ------------------ |
| `1.18/`   | 1.18.1 | 11 (default), 17 | Debian 13 (trixie) |
| `1.19/`   | 1.19.3 | 11 (default), 17 | Debian 13 (trixie) |
| `1.20/`   | 1.20.6 | 11 (default), 17 | Debian 13 (trixie) |

| Tag                         | Java                              |
| --------------------------- | --------------------------------- |
| `1.18.1-java11.0.33.1_1-02` | 11, recommended by Flink          |
| `1.18.1-java17.0.21.1_2-02` | 17, experimental support in Flink |
| `1.19.3-java11.0.33.1_1-01` | 11, recommended by Flink          |
| `1.19.3-java17.0.21.1_2-01` | 17, experimental support in Flink |
| `1.20.6-java11.0.33.1_1-01` | 11, recommended by Flink          |
| `1.20.6-java17.0.21.1_2-01` | 17, experimental support in Flink |

A tag is always the full version: Flink, [Temurin](https://hub.docker.com/_/eclipse-temurin) and the revision of this image. It never
changes, and there are no short tags like `1.18.1` or `latest`.

```bash
docker build -t my-flink:java11 1.20
docker build -t my-flink:java17 --build-arg JAVA_VERSION=17 1.20
./test.sh my-flink:java11
```

## Differences from the official image

- **No entrypoint.** You say what to run, with Flink's own scripts. The default command is `bash`.
- **No optional jars.** `opt/` is empty, see below. So there is no SQL client, SQL gateway or Python support.
- **No perl and sqlite.** Flink does not use them, and Debian has no fixes for their known vulnerabilities. To install packages on top of
  this image, run `apt-get update && apt-get install -y --fix-broken` first, it brings sqlite back.
- **Never root.** The image runs as uid 9999, so it needs no `gosu`.
- **No configuration through environment variables** (`FLINK_PROPERTIES`, `ENABLE_BUILT_IN_PLUGINS`, ...). You supply it, see below.
- jemalloc is on by default, turn it off with `-e LD_PRELOAD=`.

## Commands

| Process                      | Command                                                             |
| ---------------------------- | ------------------------------------------------------------------- |
| JobManager (session cluster) | `jobmanager.sh start-foreground -D jobmanager.rpc.address=<host>`   |
| JobManager (one job)         | `standalone-job.sh start-foreground --job-classname <class> -D ...` |
| TaskManager                  | `taskmanager.sh start-foreground -D jobmanager.rpc.address=<host>`  |
| History server               | `historyserver.sh start-foreground`                                 |

## Configuration

The image never changes its configuration when it starts. On Kubernetes, the operator mounts it from a ConfigMap. With plain Docker it is up
to you: pass `-D` options as above, or mount your own file over the default one:

```bash
docker run -v ./config.yaml:/opt/flink/conf/config.yaml:ro <image> jobmanager.sh start-foreground
```

The file is `config.yaml` since 1.19 and `flink-conf.yaml` in 1.18. Yours replaces the default completely, so it needs at least
`jobmanager.rpc.address`, and the memory sizes `jobmanager.memory.process.size` and `taskmanager.memory.process.size`.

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
`optional-jars/Dockerfile` of each version adds the ones you need where Flink loads them. It lists all of them, uncomment your lines (S3 is on as
an example). The build downloads the distribution, checks its signature and copies only your jars out of it.

```bash
docker build -t my-flink 1.20/optional-jars
```

## Releasing

A new Flink version also needs its release manager's key in both Dockerfiles (`FLINK_GPG_KEY`), and the version in the jar names of
`optional-jars/Dockerfile`.

`java11.env` and `java17.env` of each version hold the versions of the images: Flink, Java (the tag of the `eclipse-temurin` image without
`-jre`) and our own revision. The revision starts at `01`, raise it to release a fix of this repository or newer Debian packages.

GitHub Actions builds and tests all images on every push to `main` that changes the images or their test. It publishes an image to Docker Hub when its version is not there yet,
so published versions never change. The repository needs the secrets `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN`.

## License

[Apache License 2.0](LICENSE)
