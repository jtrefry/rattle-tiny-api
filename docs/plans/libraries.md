# Library inventory for Tiny API goals

Keep four Rattle libraries minimal for the Tiny API goals. Leave room to grow toward the full Axum crates later. Use consistent testable code with unit and integration tests.

## What Rattle already covers

Rattle at commit `3237c1496bb7566637d2bacf51c67d8c984d4e56` already has what the app can use from `std`:

- TCP listen, accept, connect, read/write timeouts
- DNS, files, env vars, clocks, threads, locks, signals

Rattle has no HTTP, JSON, TLS, SHA-256, or database client. `library/third_party/postgresql` is a UTF-8 automaton. `tokio` is a license stub.

Community crates such as rattly stay out. Standing rules: Axum as the guide, Rattle and `std` only.

## Axum crates as the design guide

Rust Axum is a stack of crates. Use those crates as the interface and behavior guide. Rattle has no published ports of this stack.

These crates are open source. Their licenses allow a Rattle port, including modification and redistribution:

- MIT: [`axum`](https://github.com/tokio-rs/axum), [`axum-core`](https://github.com/tokio-rs/axum), [`hyper`](https://github.com/hyperium/hyper), [`http-body`](https://github.com/hyperium/http-body), [`tower`](https://github.com/tower-rs/tower), [`tower-http`](https://github.com/tower-rs/tower-http), [`tokio`](https://github.com/tokio-rs/tokio)
- MIT or Apache-2.0: [`http`](https://github.com/hyperium/http), [`serde_json`](https://github.com/serde-rs/json), [`reqwest`](https://github.com/seanmonstar/reqwest)

A port that translates their source is a derivative work. Keep the original copyright and license notices on that code.

This project writes original Rattle code and uses those crates as the API and behavior guide. That keeps each new repo MIT, copyright 2026 James Trefry. If a later change copies or translates upstream source, that crate’s license files travel with it.

- [`http`](https://docs.rs/http) and [`http-body`](https://docs.rs/http-body): `Request`, `Response`, method, URI, headers, status, body. Guide for `rattle-http` types.
- [`hyper`](https://docs.rs/hyper): HTTP/1.1 server and client on a TCP connection. Guide for `rattle-http` parse, write, and outbound calls.
- [`axum`](https://docs.rs/axum) and [`axum-core`](https://docs.rs/axum-core): `Router`, handlers, extractors (`Path`, `Query`, `Json`, `State`), `IntoResponse`, `serve`. Guide for `rattle-axum`.
- [`tower`](https://docs.rs/tower) and [`tower-http`](https://docs.rs/tower-http): middleware for limits, timeouts, request IDs, tracing, and auth. Guide for those behaviors inside `rattle-axum`.
- [`serde_json`](https://docs.rs/serde_json): JSON values and encode/decode. Guide for `rattle-json`. Skip `serde` derives. Rattle has no procedural macros.
- [`tokio`](https://docs.rs/tokio): Axum’s runtime and `TcpListener`. Guide for `serve` only. Use Rattle `std` threads and `std::net`.
- [`reqwest`](https://docs.rs/reqwest): common HTTP client used beside Axum. Guide for the client half of `rattle-http`. Goal 9 stays HTTP.

Axum has no database crate, no OpenAPI crate, and no TLS of its own. Goal 8 uses `rattle-postgres`. Goal 6 writes OpenAPI JSON in the app. Goal 11 leaves HTTPS to Cloud Run.

## Needed slice

The Rust crates are full libraries. They include extensions the Tiny API goals do not need. The Rattle libraries start with only the slice below.

Design each crate so later work can grow toward the matching full library: same names and module layout as the guide crate where they fit, small public APIs now. Add a skipped feature when a later goal needs it.

Keep now:

- `http`: method, URI path and query, headers, status, request, response, buffered body
- `hyper`: HTTP/1.1 parse and write, keep-alive, Content-Length, server accept loop, simple client request
- `axum`: `Router`, `get`/`post`/`put`/`delete`, handlers, `Path`, `Query`, `Json`, `State`, `IntoResponse`, `serve`, graceful shutdown
- `tower-http` behaviors inside `rattle-axum`: body size limit, timeout, request ID, request log, Bearer check
- `serde_json`: parse and write objects, arrays, strings, numbers, `true`, `false`, `null`
- `reqwest` shape for goal 9: HTTP GET and POST with headers and body

Leave for later, if a future goal needs them:

- HTTP/2, WebSockets, SSE, multipart, CONNECT, upgrades, trailers
- TLS, HTTPS clients, cookies, redirects, proxies, compression
- Tokio runtime, Tower `Service`/`Layer` crate, serde derives
- Axum form, macros, `OriginalUri`, static files, CORS
- `tower-http` compression, CORS, fs, metrics, redirects
- Full `serde_json` extras such as raw values and arbitrary-precision numbers
- Database drivers other than PostgreSQL

## Names

Align each library name with the Axum crate that guides it. Prefix with `rattle-` so the repo is distinct from the Rust crate.

- `rattle-http` follows `http` and `hyper`
- `rattle-axum` follows `axum`
- `rattle-json` follows `serde_json`. The name skips `serde` because this crate is JSON, and Rattle has no serde derives
- `rattle-postgres` has no Axum crate. Name it for the database it speaks
- `rattle-crypto` follows RustCrypto's `sha2`, `hmac`, and `pbkdf2`, which it ports

Jobs for `tokio`, `tower`, `tower-http`, `reqwest`, `ports`, and `store` live in `std`, `rattle-axum`, `rattle-http`, or the app.

## Repo layout

The four libraries are separate GitHub repos. Sibling clones in one parent folder are a common local-dev layout for unpublished Bazel or path dependencies. They are a development convenience.

Each repo is its own Bazel module. The app and `rattle-axum` depend on sibling paths during development. Allow an env var or documented override if a clone lives elsewhere. When a library has a tag, consumers can later point Bazel at that git revision.

```
parent/
  rattle/rattle          compiler and std
  rattle-tiny-api        framework library, ports, store adapters, docs
  rattle-http
  rattle-axum
  rattle-json
  rattle-postgres
  rattle-crypto
  rattle-gzip
```

`rattle-tiny-api` is the framework library. Its modules are config, errors, ports, store adapters, OpenAPI helpers, and `run`. It holds no routes of its own.

Rattle builds with Bazel. Each library can version and ship on its own. On the VM, `MODULE.bazel` uses `local_path_override` for `rattle` and for each sibling library.

## Publishing

Rattle has no official crates.io-style registry. Official builds use Bazel modules.

Publish a library by tagging a GitHub release, such as `v0.1.0`. Consumers can then depend on that git revision with Bazel. Local development keeps using sibling paths.

Community tools exist: `rattle-pm` installs tagged git repos, and `rattlebell` is an alpha registry. This project stays on Bazel and git tags unless a later decision adopts one of those tools.

Each library repo README states its tag and Bazel dependency form when that repo is created.

## Separate library repos to create

Each repo is MIT, copyright 2026 James Trefry, under `github.com/jtrefry`. Build with Bazel against the local Rattle tree. HTTP/1.1 only. Blocking sockets and one thread per connection. Follow the Axum crate stack above. Write original Rattle code.

### 1. `rattle-http`

HTTP/1.1 types, request parse, response write, and a small client.

- Goals: 1 (serve), 3 (size limits and timeouts), 9 (call other APIs over HTTP)
- Uses: `std::net`, `std::io`
- Scope: method, path, headers, body, status, keep-alive. Reject oversized or malformed requests. Outbound calls are HTTP only.

### 2. `rattle-json`

JSON parse and write for a documented subset: objects, arrays, strings, numbers, `true`, `false`, `null`.

- Goals: 2 (JSON bodies), 3 (structured errors), 6 (OpenAPI document), 8 (row data), 9 (API payloads)
- Rattle has no serde and no procedural macros, so encoding is explicit.

### 3. `rattle-axum`

Axum-shaped API: `Router`, handlers, extractors, responses, shared `State`, `serve`.

- Goals: 1 (`serve` and health), 2 (router and extractors), 3 (errors, limits, timeouts), 4 (request log and request ID), 7 (Bearer middleware), 10 (graceful shutdown and readiness)
- Depends on: `rattle-http`, and `rattle-json` once bodies are JSON
- First slice can serve a health route with plain text. JSON extractors land with goal 2.

### 4. `rattle-postgres`

PostgreSQL client over TCP: connect, simple query, parameters, rows.

- Goal: 8 (connect to a database)
- Cloud Run can reach Cloud SQL over private TCP. SQLite is a poor fit on Cloud Run’s ephemeral disk.
- Rattle’s postgresql folder is a UTF-8 automaton, so this crate is written from the wire protocol.
- Depends on: `rattle-crypto` for SCRAM-SHA-256

### 5. `rattle-crypto`

SHA-256, HMAC-SHA-256, PBKDF2-HMAC-SHA-256, constant-time comparison, and wiping, ported from RustCrypto and tested against NIST and RFC vectors.

- Used by: `rattle-postgres` for SCRAM sign-in, `rattle-axum` for Bearer key checks
- Holds only primitives those libraries use. Every change needs a test that fails without it.

## Stays in `rattle-tiny-api`

These use `std` or the libraries above.

- App routes, including health and later readiness
- Config from env (goal 3)
- Store port, with a file adapter (goal 5) and later a Postgres adapter (goal 8)
- Outbound HTTP port, with a `rattle-http` client adapter (goal 9)
- OpenAPI JSON served by the app (goal 6)
- API key list and Bearer check (goal 7)
- Cloud Run image and HTTPS at the edge (goal 11)

The app speaks HTTP only. Cloud Run terminates HTTPS.

## Build order

1. Docs PR in `rattle-tiny-api`: `docs/plans/libraries.md`, `docs/architecture/`, `AGENTS.md`, `CLAUDE.md`, README updates. Progress stays `0/11`.
2. Create `rattle-http` and `rattle-axum` repos when goal 1 starts. Then `serve` and a health route. Health returns `200` and body `ok`. Add CI with that first code change.
3. `rattle-json`, then extractors and JSON responses (goal 2)
4. Limits, timeouts, errors, logging, request IDs (goals 3–4)
5. File store, OpenAPI, API keys (goals 5–7)
6. `rattle-postgres` (goal 8)
7. HTTP client calls, shutdown, Cloud Run (goals 9–11)

Create each library repo when its first goal needs it. Keep a working server after every change. Land unit and integration tests with the code they cover.

## CI

Add GitHub Actions when the first Rattle code lands. Skip CI on the docs-only PR.

CI uses a prebuilt compiler. Bootstrap takes hours and wants 32 GiB. A public `ubuntu-latest` runner has 4 CPUs and 16 GB, which is Rattle’s minimum for normal use.

- Runner: `ubuntu-24.04`, x86-64 Linux
- Compiler: commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`, SHA-256 `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`
- Job: `bazel test` for the crate, including `rattle_test`
- Cache Bazel and the standard library proofs
- Pin any unofficial setup action by commit, and check the compiler hash
- Pin each library checkout to a commit on its `main` branch
- If a hosted runner runs out of memory or disk, move the job to a self-hosted runner on `rattle-build`

Document the workflow in the README when CI lands.
