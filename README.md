# Rattle Tiny API

A small HTTP API written in [Rattle](https://github.com/anthropics/rattle). Axum is the guide for the shape: routes, handlers, extractors, and a `serve` entry point.

## Progress

11/11 goals complete (100%)

- [x] 1. Serve HTTP with a health route
- [x] 2. Router, handlers, extractors, responses, state
- [x] 3. Config, structured errors, size limits, timeouts
- [x] 4. Request log and request ID
- [x] 5. File system and a file-backed store
- [x] 6. OpenAPI specification
- [x] 7. Bearer API keys on protected routes
- [x] 8. Database
- [x] 9. Call other APIs over HTTP
- [x] 10. Graceful shutdown and readiness
- [x] 11. Host on Cloud Run with HTTPS

## System

```mermaid
flowchart TB
    client[Client]
    cloudRun[Cloud Run]
    app[rattle-tiny-api]
    axum[rattle-axum]
    http[rattle-http]
    json[rattle-json]
    postgres[rattle-postgres]
    client --> cloudRun --> app
    app --> axum
    app --> json
    app --> postgres
    axum --> http
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class client,cloudRun,app,axum,http,json,postgres box
```

The app speaks HTTP. Cloud Run terminates HTTPS. Set `PGHOST` to store notes in PostgreSQL.

## Security warning

This code is not ready for production use.

- [Rattle](https://github.com/anthropics/rattle) is a research preview. Anthropic states that it is not maintained, not security audited, and should not be used for production.
- Rattle targets x86-64 Linux only. The compiler, standard library, and proofs are incomplete.
- Builds that skip proofs (`--unproved`) carry no safety or correctness guarantees.
- This app speaks HTTP only. Rattle has no TLS. Clients can still use HTTPS: Cloud Run accepts the HTTPS request, forwards HTTP to the app, and returns the app’s reply to the client as HTTPS. The app cannot open HTTPS connections to other APIs.
- Auth, request limits, and logging will be first versions. They are not a security review.

Treat this repository as a learning project.

## Goals

Standing rules for every change:

- Follow Axum’s interface as the design guide.
- Keep dependencies minimal. Use Rattle and its standard library.
- Favor efficiency and speed in the server, the handlers, and the build.
- Make the code easy for an AI to extend.
- Use clean, documented software patterns.

Implement in this order:

1. Serve HTTP on x86-64 Linux, with a health route and a `serve` entry point.
2. Add an Axum-shaped router, handlers, extractors, responses, and shared state.
3. Load config, return structured errors, and enforce request size limits and timeouts.
4. Log requests and attach a request ID.
5. Read and write the file system, with a file-backed store.
6. Publish an OpenAPI specification.
7. Require Bearer API keys on protected routes.
8. Connect to a database.
9. Call other APIs over HTTP. Outbound HTTPS is unavailable until TLS exists.
10. Shut down gracefully and expose readiness.
11. Host the API on GCP Cloud Run with HTTPS.

## Approach

Each change should leave a working server. On Cloud Run, clients use HTTPS. Cloud Run terminates TLS, forwards HTTP to the container, and sends the container’s HTTP reply back as HTTPS. The app itself reads and writes HTTP, including calls to other APIs. Notes use the file store by default. Set `PGHOST` to use PostgreSQL.

## Run

```
bazel test //:tiny_api_test
bazel build //:tiny_api
./bazel-bin/tiny_api
```

The server listens on `0.0.0.0` and `PORT`, default `8080`. Health is `GET /health` and returns `200` with body `ok`. Readiness is `GET /ready` and returns `200` with body `ok` when the store is up. `SIGINT` and `SIGTERM` stop the accept loop. Edge errors return JSON of the form `{"error":"..."}`. Each response carries `x-request-id`. The server logs method, path, status, request ID, and duration on stderr.

Config comes from the environment:

- `PORT`, default `8080`
- `MAX_HEADER_BYTES`, default `8192`
- `MAX_BODY_BYTES`, default `1048576`
- `REQUEST_TIMEOUT_MS`, default `30000`
- `GREETING`, default `hello`
- `DATA_DIR`, default `data`
- `API_KEYS`, comma-separated Bearer keys. Empty means `/notes` rejects every request.
- `PGHOST`. When set, notes use PostgreSQL.
- `PGPORT`, default `5432`
- `PGUSER`, default `tiny`
- `PGPASSWORD`, default `tiny`
- `PGDATABASE`, default `tiny`
- `UPSTREAM_URL`. Absolute `http://` URL used by `/upstream`.

`PUT /notes/{id}` stores a JSON body. `GET /notes/{id}` returns it. Note ids use letters, digits, `-`, and `_`. Those routes require `Authorization: Bearer <key>`.

`GET /upstream` fetches `UPSTREAM_URL`. `POST /upstream` sends a JSON body to that URL. The app speaks HTTP, so the URL must use `http://`.

`GET /openapi.json` returns the OpenAPI 3.0 document for these routes.

```
curl -sS http://127.0.0.1:8080/health
./scripts/smoke.sh bazel-bin/tiny_api
```

A faster unproved build:

```
bazel build //:tiny_api_unproved
```

## Local clones

Develop on x86-64 Linux. Sibling clones under one parent folder are the local Bazel layout:

```
git clone https://github.com/anthropics/rattle.git
git clone https://github.com/jtrefry/rattle-tiny-api.git
git clone https://github.com/jtrefry/rattle-http.git
git clone https://github.com/jtrefry/rattle-axum.git
git clone https://github.com/jtrefry/rattle-json.git
git clone https://github.com/jtrefry/rattle-postgres.git
```

On the VM those folders live under `/home/j`.

Build the Rattle compiler in the `rattle` clone before the first app build. See the [Rattle README](https://github.com/anthropics/rattle).

## Publishing

Rattle has no official crate registry. Publish a library by tagging a GitHub release, such as `v0.1.0`. Consumers depend on that git revision with Bazel. Local builds use sibling clones.

## Cloud Run

Build the x86-64 Linux binary, copy it next to the Dockerfile, and build the image:

```
bazel build //:tiny_api
cp bazel-bin/tiny_api tiny_api
docker build --platform linux/amd64 -t tiny-api .
```

Cloud Run terminates HTTPS and forwards HTTP to the container. The process listens on `0.0.0.0` and `PORT`. Set `DATA_DIR=/tmp/data` because the container disk is ephemeral. A live revision is at `https://rattle-tiny-api-558384276158.us-central1.run.app`.

```
curl -sS https://rattle-tiny-api-558384276158.us-central1.run.app/health
```

## CI

GitHub Actions runs `bazel test //:tiny_api_test` and `scripts/smoke.sh` on `ubuntu-24.04`.

The job checks out Rattle at commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`, installs the prebuilt compiler from the [`rattle-3237c14`](https://github.com/jtrefry/rattle-tiny-api/releases/tag/rattle-3237c14) release, and checks SHA-256 `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`. Sibling library clones come from GitHub. If a hosted runner runs out of memory or disk, move the job to a self-hosted runner on the build VM.

## Docs

- [docs/architecture/](docs/architecture/README.md): system diagrams and coding patterns
- [docs/plans/libraries.md](docs/plans/libraries.md): library inventory and build order
- [AGENTS.md](AGENTS.md): notes for AI agents

## License

MIT License. See [LICENSE](LICENSE).
