# Architecture

Rattle Tiny API is a generic framework for HTTP APIs, built as a Bazel library. It holds no app or sample routes. Each API lives in its own repo and depends on it. Cloud Run terminates HTTPS.

This folder records the system layout, the library split, and the coding patterns. The patterns follow Axum: `Router`, handlers, extractors, `State`, and `serve`.

Diagrams use Mermaid. Leave the theme unset. Use `fill:none`, stroke only, and no label `color`. That keeps the lines readable in light and dark themes.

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
    db[PostgreSQL]
    client --> cloudRun --> app --> tiny
    tiny --> axum
    tiny --> json
    tiny --> postgres
    axum --> http
    postgres --> db
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class client,cloudRun,app,tiny,axum,http,json,postgres,db box
```

The framework uses `rattle-http`, `rattle-json`, `rattle-axum`, `rattle-postgres`, and `rattle-crypto`, which holds SHA-256, HMAC, PBKDF2, and constant-time comparison for the other two. An API's store is the file store unless `PGHOST` is set.

## Libraries

```mermaid
flowchart TB
    app[rattle-tiny-api]
    axum[rattle-axum]
    http[rattle-http]
    json[rattle-json]
    postgres[rattle-postgres]
    crypto[rattle-crypto]
    app --> axum
    app --> json
    app --> postgres
    axum --> http
    axum --> crypto
    postgres --> crypto
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class app,axum,http,json,postgres,crypto box
```

Each library is its own repository. The framework depends on them. Libraries depend downward.

## Request path

```mermaid
flowchart LR
    client[Client]
    cloudRun[Cloud Run]
    serve[serve]
    router[Router]
    handler[Handler]
    response[Response]
    client --> cloudRun --> serve --> router --> handler --> response
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class client,cloudRun,serve,router,handler,response box
```

`serve` accepts connections. `rattle-http` parses the request. `rattle-axum` routes it. The handler returns a response. `rattle-http` writes it.

## Ports and adapters

```mermaid
flowchart LR
    httpAdapter[HTTP adapter]
    handler[Handler]
    port[Port]
    store[File or Postgres adapter]
    outbound[HTTP client adapter]
    httpAdapter --> handler
    handler --> port
    port --> store
    port --> outbound
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class httpAdapter,handler,port,store,outbound box
```

Handlers depend on ports. Adapters implement those ports. Ports live in this framework, along with the file and PostgreSQL store adapters. Protocol adapters live in the library repos.

## Tests

```mermaid
flowchart TB
    unit[Unit tests]
    integration[Integration tests]
    unit --> integration
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class unit,integration box
```

Unit tests cover parse, routing, and handlers. Integration tests start a server on a free port and check responses.

## Local clones

Local Bazel builds use sibling clones under one parent folder:

```
/home/j/rattle/rattle
/home/j/rattle-tiny-api
/home/j/rattle-http
/home/j/rattle-axum
/home/j/rattle-json
/home/j/rattle-postgres
```

`MODULE.bazel` uses `local_path_override` for the compiler and for each sibling library.

## Publishing

Rattle has no official crate registry. Publish a library by tagging a GitHub release, such as `v0.1.0`. Consumers depend on that git revision with Bazel. Local development keeps using sibling paths.

See [patterns.md](patterns.md) for the coding rules.
