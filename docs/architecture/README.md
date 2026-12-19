# Architecture

Rattle Tiny API is an HTTP service. Cloud Run terminates HTTPS.

This folder records the system layout, the library split, and the coding patterns. The patterns follow Axum: `Router`, handlers, extractors, `State`, and `serve`.

Diagrams use Mermaid. Leave the theme unset. Use `fill:none`, stroke only, and no label `color`. That keeps the lines readable in light and dark themes.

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
    db[PostgreSQL]
    client --> cloudRun --> app
    app --> axum
    app --> json
    app --> postgres
    axum --> http
    postgres --> db
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class client,cloudRun,app,axum,http,json,postgres,db box
```

The app uses `rattle-http`, `rattle-json`, `rattle-axum`, and `rattle-postgres`. Notes use the file store unless `PGHOST` is set.

## Libraries

```mermaid
flowchart TB
    app[rattle-tiny-api]
    axum[rattle-axum]
    http[rattle-http]
    json[rattle-json]
    postgres[rattle-postgres]
    app --> axum
    app --> json
    app --> postgres
    axum --> http
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class app,axum,http,json,postgres box
```

Each library is its own repository. The app depends on them. Libraries depend downward.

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

Handlers depend on ports. Adapters implement those ports. Ports live in this app. Reusable adapters live in the library repos. The file adapter lives in this app.

## Tests

```mermaid
flowchart TB
    unit[Unit tests]
    integration[Integration tests]
    smoke[Smoke script]
    unit --> integration --> smoke
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class unit,integration,smoke box
```

Unit tests cover parse, routing, and handlers. Integration tests start the server and check responses. The smoke script hits the built binary.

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
