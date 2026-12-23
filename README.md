# Rattle Tiny API

A small, generic framework for building HTTP APIs in [Rattle](https://github.com/anthropics/rattle). Axum is the guide for the shape: routes, handlers, extractors, and a `serve` entry point.

The framework bundles what every API needs on top of `rattle-axum`, `rattle-http`, `rattle-json`, `rattle-postgres`, and `rattle-crypto`: config, JSON errors, size limits and timeouts, request IDs and logs, a store port with file and PostgreSQL adapters, OpenAPI, Bearer API keys, an outbound HTTP client, readiness and graceful shutdown, and Cloud Run packaging. An API project depends on this repo and adds only its own routes and records.

This repo holds no app-specific code and no sample app. It builds a Bazel library, `@rattle_tiny_api//:tiny_api`. Apps such as Rattle Trail keep their own routes and records in their own repos.

## Progress

14/16 goals complete (88%)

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
- [x] 12. Export the framework as a library target other API repos depend on
- [x] 13. Remove the sample app routes from the framework
- [ ] 14. Add generic store operations: list and delete
- [x] 15. Document how to build a new API on the framework
- [ ] 16. Tag a release that API repos can pin

## System

```mermaid
flowchart TB
    client[Client]
    cloudRun[Cloud Run]
    app[Your API]
    tiny[rattle-tiny-api]
    axum[rattle-axum]
    http[rattle-http]
    json[rattle-json]
    postgres[rattle-postgres]
    crypto[rattle-crypto]
    client --> cloudRun --> app --> tiny
    tiny --> axum
    tiny --> json
    tiny --> postgres
    axum --> http
    axum --> crypto
    postgres --> crypto
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class client,cloudRun,app,tiny,axum,http,json,postgres,crypto box
```

An API speaks HTTP. Cloud Run terminates HTTPS. Set `PGHOST` to use the PostgreSQL store.

## Security warning

This code is not ready for production use.

- [Rattle](https://github.com/anthropics/rattle) is a research preview. Anthropic states that it is not maintained, not security audited, and should not be used for production.
- Rattle targets x86-64 Linux only. The compiler, standard library, and proofs are incomplete.
- Builds that skip proofs (`--unproved`) carry no safety or correctness guarantees.
- APIs built on this framework speak HTTP only. Rattle has no TLS. Clients can still use HTTPS: Cloud Run accepts the HTTPS request, forwards HTTP to the app, and returns the API’s reply to the client as HTTPS. An API cannot open HTTPS connections to other APIs, and the PostgreSQL client cannot use TLS. Keep the database on loopback or a private network. The client only accepts a login once the server proves it knows the password with a SCRAM-SHA-256 signature. Cleartext and MD5 password auth are refused, and so is a server that skips the proof.
- Auth, request limits, and logging will be first versions. They are not a security review.

Treat this repository as a learning project.

## Goals

Standing rules for every change:

- Follow Axum’s interface as the design guide.
- Keep dependencies minimal. Use Rattle and its standard library.
- Favor efficiency and speed in the server, the handlers, and the build.
- Make the code easy for an AI to extend.
- Keep everything generic. App-specific routes, records, and rules belong in the app's repo.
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
12. Export the framework as a Bazel library target, so another API repo can depend on it instead of copying it.
13. Remove the sample app routes, so the framework holds only generic code.
14. Add `list` and `delete` to the store port and to the file, memory, and PostgreSQL adapters.
15. Write a guide for building a new API on the framework: wiring config, a store, routes, auth, and OpenAPI.
16. Tag a GitHub release that API repos can pin with Bazel.

## Approach

Each change should leave a working framework other API repos can build on. On Cloud Run, clients use HTTPS. Cloud Run terminates TLS, forwards HTTP to the container, and sends the container’s HTTP reply back as HTTPS.

## Use

Depend on `@rattle_tiny_api//:tiny_api` from the API's `BUILD.bazel`, build a router with the API's own routes, and call `tiny_api::run`:

```rust
use std::sync::Arc;
use json::{FromJson, Schema, ToJson};
use tiny_api::axum::{HttpError, Json, Path, State};
use tiny_api::{documented, open_store, router, run, Config, Store};

type App = Arc<dyn Store>;

#[derive(FromJson, ToJson, Schema)]
struct Note {
    /// Plain text.
    text: String,
}

fn save(State(store): State<App>, Path(id): Path<String>, Json(note): Json<Note>) -> Result<Json<Note>, HttpError> {
    store.put(&id, note.text.as_bytes()).map_err(|_| HttpError::internal("store failed"))?;
    Ok(Json(note))
}

fn main() -> std::io::Result<()> {
    let config = Config::from_env()?;
    let store = open_store(&config, "notes")?;
    let api = router(&config, store.clone(), store).put("/notes/{id}", save).doc("Write a note");
    run(&config, documented(api, "Notes", "1.0.0"))
}
```

Every route needs one of the `API_KEYS`, unless `.public()` follows it. The types and `.doc(...)` are the API's documentation: nothing lists the routes twice.

The framework provides:

- `Config::from_env` for the settings below
- `run`, which listens on `BIND_ADDRESS` and `PORT`, serves until `SIGINT` or `SIGTERM`, then lets open requests finish
- `Store`, a key-value port, with `FileStore`, `PostgresStore`, and `MemoryStore` for tests. `open_store` picks PostgreSQL when `PGHOST` is set. Keys are 1 to 64 ASCII letters, digits, `-`, or `_`
- `HttpClient`, an outbound port, with `HttpAdapter` and `MemoryHttp` for tests
- `router`, which needs a key on every route that is not `.public()`, with `/health` and `/ready` built in
- `documented`, which adds `/openapi.json`, an OpenAPI 3.1 document made from the handlers' types
- `axum::HttpError` for `{"error":"..."}` answers, such as `HttpError::not_found("no such note")`
- Request IDs on `x-request-id`, a request log on stderr, Bearer keys, size limits, a whole-request deadline, a connection cap, and HEAD on GET routes, all from `rattle-axum`

Config comes from the environment:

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
bazel test //:tiny_api_test
```

The PostgreSQL tests expect a local server with role `tiny`, password `tiny`, and database `tiny`. CI starts one. Those names are test-only. The framework has no default credentials.

## Local clones

Develop on x86-64 Linux. Sibling clones under one parent folder are the local Bazel layout:

```
git clone https://github.com/anthropics/rattle.git
git clone https://github.com/jtrefry/rattle-tiny-api.git
git clone https://github.com/jtrefry/rattle-http.git
git clone https://github.com/jtrefry/rattle-axum.git
git clone https://github.com/jtrefry/rattle-json.git
git clone https://github.com/jtrefry/rattle-postgres.git
git clone https://github.com/jtrefry/rattle-crypto.git
```

On the VM those folders live under `/home/j`.

Build the Rattle compiler in the `rattle` clone before the first app build. See the [Rattle README](https://github.com/anthropics/rattle).

## Publishing

Rattle has no official crate registry. Publish a library by tagging a GitHub release, such as `v0.1.0`. Consumers depend on that git revision with Bazel. Local builds use sibling clones.

## Cloud Run

Build the API's x86-64 Linux binary, copy it next to this repo's `Dockerfile`, and build the image:

```
cp bazel-bin/my_api my_api
docker build --platform linux/amd64 --build-arg BINARY=my_api -t my-api .
```

The image runs as an unprivileged user. Cloud Run terminates HTTPS and forwards HTTP to the container. The image sets `BIND_ADDRESS=0.0.0.0`, which Cloud Run needs. A Cloud Run image of your own must set it too. Set `DATA_DIR=/tmp/data` because the container disk is ephemeral.

## CI

GitHub Actions runs `bazel test //:tiny_api_test` on `ubuntu-24.04`, with a read-only token.

The job checks out Rattle at commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`, installs the prebuilt compiler from the [`rattle-3237c14`](https://github.com/jtrefry/rattle-tiny-api/releases/tag/rattle-3237c14) release, and checks SHA-256 `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`. Sibling library clones come from GitHub, each pinned to a commit on its `main` branch. A change that needs a newer library bumps that library's `ref` in `.github/workflows/test.yml`. If a hosted runner runs out of memory or disk, move the job to a self-hosted runner on the build VM.

## Docs

- [docs/architecture/](docs/architecture/README.md): system diagrams and coding patterns
- [docs/plans/libraries.md](docs/plans/libraries.md): library inventory and build order
- [AGENTS.md](AGENTS.md): notes for AI agents

## License

MIT License. See [LICENSE](LICENSE).
