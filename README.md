# Rattle Tiny API

A small HTTP API written in [Rattle](https://github.com/anthropics/rattle). Axum is the guide for the shape: routes, handlers, extractors, and a `serve` entry point.

## Progress

0/11 goals complete (0%)

- [ ] 1. Serve HTTP with a health route
- [ ] 2. Router, handlers, extractors, responses, state
- [ ] 3. Config, structured errors, size limits, timeouts
- [ ] 4. Request log and request ID
- [ ] 5. File system and a file-backed store
- [ ] 6. OpenAPI specification
- [ ] 7. Bearer API keys on protected routes
- [ ] 8. Database
- [ ] 9. Call other APIs over HTTP
- [ ] 10. Graceful shutdown and readiness
- [ ] 11. Host on Cloud Run with HTTPS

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

The app speaks HTTP. Cloud Run terminates HTTPS. `rattle-postgres` lands with the database goal.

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

Each change should leave a working server. On Cloud Run, clients use HTTPS. Cloud Run terminates TLS, forwards HTTP to the container, and sends the container’s HTTP reply back as HTTPS. The app itself reads and writes HTTP, including calls to other APIs. The first store is a file. A database client comes later.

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

On the VM those folders live under `/home/j`. Create each library repo when its first goal needs it.

## Publishing

Rattle has no official crate registry. Publish a library by tagging a GitHub release, such as `v0.1.0`. Consumers depend on that git revision with Bazel. Local builds use sibling clones.

## Docs

- [docs/architecture/](docs/architecture/README.md): system diagrams and coding patterns
- [docs/plans/libraries.md](docs/plans/libraries.md): library inventory and build order
- [AGENTS.md](AGENTS.md): notes for AI agents

## License

MIT License. See [LICENSE](LICENSE).
