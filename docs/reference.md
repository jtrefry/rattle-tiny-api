# Reference

## What the framework provides


- `Kit::from_env`, which reads the settings below and opens the store. `Kit::test(key)` is for tests, with a store in memory
- `run`, which listens on `BIND_ADDRESS` and `PORT`, serves until `SIGINT` or `SIGTERM`, then lets open requests finish
- `Store`, records by key, in PostgreSQL when `PGHOST` is set and otherwise in files. `read` and `write` keep JSON types, and their errors are ready to return. A write is all there or not at all, even after a crash. `delete` says whether there was a record. `list(prefix, after, limit)` gives a page of keys in order: `after` is the last key of the page before, or `""`. In files it reads the names of the whole folder, so use PostgreSQL for many thousands of records. Keys are 1 to 64 ASCII letters, digits, `-`, or `_`
- `routes!`, which needs a key on every route that is not `public`, with `/health`, `/ready`, and `/openapi.json` built in. The last is an OpenAPI 3.1 document made from the handlers' types
- `axum::HttpError` for `{"error":"..."}` answers, such as `HttpError::not_found("no such note")`
- `axum::Remote`, a typed client for another JSON API
- `axum::call(&app, &request)`, which answers a request in a test, with no network
- Request IDs on `x-request-id`, a request log on stderr, Bearer keys, size limits, a whole-request deadline, a connection cap, and HEAD on GET routes, all from `rattle-axum`

## Settings

They come from the environment:

- `BIND_ADDRESS`, default `127.0.0.1`, so only this machine can connect. The server speaks plain HTTP. Set `0.0.0.0` only where something in front of it terminates HTTPS and a firewall or private network blocks direct access
- `PORT`, default `8080`
- `MAX_HEADER_BYTES`, default `8192`
- `MAX_BODY_BYTES`, default `1048576`
- `REQUEST_TIMEOUT_MS`, default `30000`. Deadline for reading one request, and the idle wait between keep-alive requests
- `MAX_CONNECTIONS`, default `256`. Extra connections get `503`
- `DATA_DIR`, default `data`
- `API_KEYS`, comma-separated Bearer keys. Empty means protected routes reject every request
- `PGHOST`. When set, the store uses PostgreSQL and `PGUSER`, `PGPASSWORD`, and `PGDATABASE` are required
- `PGPORT`, default `5432`

## Test

```
bazel test //:tiny_api_test //:notes
```

The PostgreSQL tests expect a local server with role `tiny`, password `tiny`, and database `tiny`. CI starts one. Those names are test-only. The framework has no default credentials.

## Cloud Run

Build the API's x86-64 Linux binary, copy it next to this repo's `Dockerfile`, and build the image:

```
cp bazel-bin/my_api my_api
docker build --platform linux/amd64 --build-arg BINARY=my_api -t my-api .
```

The image runs as an unprivileged user. Cloud Run terminates HTTPS and forwards HTTP to the container. The image sets `BIND_ADDRESS=0.0.0.0`, which Cloud Run needs. A Cloud Run image of your own must set it too. Set `DATA_DIR=/tmp/data` because the container disk is ephemeral.

## CI

GitHub Actions runs `bazel test //:tiny_api_test //:notes` on `ubuntu-24.04`, with a read-only token.

The job checks out Rattle at commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`, installs the prebuilt compiler from the [`rattle-3237c14`](https://github.com/jtrefry/rattle-tiny-api/releases/tag/rattle-3237c14) release, and checks SHA-256 `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`. Sibling library clones come from GitHub, each pinned to a commit on its `main` branch. `scripts/pins.py update` moves every pin to its library's current `main`, and `scripts/pins.py check` says in seconds whether the pinned commits fit together. CI runs the check before it builds. If a hosted runner runs out of memory or disk, move the job to a self-hosted runner on the build VM.

## Publishing

Rattle has no official crate registry. Publish a library by tagging a GitHub release, such as `v0.1.0`. Consumers depend on that git revision with Bazel. Local builds use sibling clones.
