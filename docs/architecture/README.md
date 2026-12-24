# Architecture

Rattle Tiny API is a generic framework for HTTP APIs, built as a Bazel library. It holds no app or sample routes. Each API lives in its own repo and depends on it. Cloud Run terminates HTTPS.

This folder records the system layout, the library split, and the coding patterns. Handlers, extractors, and `State` follow Axum. Routes are one table that the compiler checks.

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

The framework uses `rattle-http`, `rattle-json`, `rattle-axum`, `rattle-postgres`, `rattle-gzip`, which compresses WebSocket messages, and `rattle-crypto`, which holds SHA-256, HMAC, PBKDF2, and constant-time comparison. An API's records are in files unless `PGHOST` is set.

## Libraries

```mermaid
flowchart TB
    app[rattle-tiny-api]
    axum[rattle-axum]
    http[rattle-http]
    json[rattle-json]
    postgres[rattle-postgres]
    crypto[rattle-crypto]
    gzip[rattle-gzip]
    app --> axum
    app --> json
    app --> postgres
    axum --> http
    axum --> crypto
    axum --> gzip
    postgres --> crypto
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class app,axum,http,json,postgres,crypto,gzip box
```

Each library is its own repository. The framework depends on them. Libraries depend downward.

## Request path

```mermaid
flowchart LR
    client[Client]
    cloudRun[Cloud Run]
    serve[serve]
    routes[Route table]
    handler[Handler]
    response[Response]
    client --> cloudRun --> serve --> routes --> handler --> response
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class client,cloudRun,serve,routes,handler,response box
```

`serve` accepts connections. `rattle-http` parses the request. `rattle-axum` checks the key and finds the route. The handler returns a response. `rattle-http` writes it.

## Records and other APIs

```mermaid
flowchart LR
    handler[Handler]
    store[Store]
    files[Files]
    postgres[PostgreSQL]
    memory[Memory, in tests]
    remote[Remote]
    other[Another API]
    handler --> store
    handler --> remote --> other
    store --> files
    store --> postgres
    store --> memory
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class handler,store,files,postgres,memory,remote,other box
```

`Store` is one type with three places to keep records, chosen at startup. It is not a trait: a trait object cannot carry the proof that a call never panics. `Remote`, in `rattle-axum`, is the typed client for another JSON API.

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
rattle/rattle
rattle-tiny-api
rattle-http
rattle-axum
rattle-json
rattle-postgres
rattle-crypto
rattle-gzip
```

`MODULE.bazel` uses `local_path_override` for the compiler and for each sibling library.

## Publishing

Rattle has no official crate registry. Publish a library by tagging a GitHub release, such as `v0.1.0`. Consumers depend on that git revision with Bazel. Local development keeps using sibling paths.

See [patterns.md](patterns.md) for the coding rules.
