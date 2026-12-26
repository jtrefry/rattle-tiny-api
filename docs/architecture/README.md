# Architecture

Rattle Tiny API is a generic framework for HTTP APIs, built as a Bazel library. It holds no app or sample routes. Each API lives in its own repo and depends on it. Cloud Run terminates HTTPS.

This folder records the system layout, the library split, and the coding patterns. Handlers, extractors, and `State` follow Axum. Routes are one table that the compiler checks.

Diagrams use Mermaid. Leave the theme unset. Use `fill:none`, stroke only, and no label `color`. That keeps the lines readable in light and dark themes.

## System

```mermaid
flowchart TB
    client[Client]
    cloudRun[Cloud Run]
    app[Your API, on rattle-tiny-api]
    records[Files or PostgreSQL]
    client --> cloudRun --> app --> records
    classDef box fill:none,stroke:#64748b,stroke-width:1.5px
    class client,cloudRun,app,records box
```

Where the records are is the API's choice, in a library of its own. An API without records has none of them.

## Libraries

The framework is built on small libraries, each in a repository of its own. [The map](https://github.com/jtrefry/rattle-framework/blob/main/docs/dependencies.md) shows all of them and how they fit together.

## Request path

```mermaid
flowchart TB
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

`serve` accepts connections. `rattle-http` parses the request. `rattle-axum` finds the route. The handler's first argument, `ApiKey`, checks the key. The handler returns a response. `rattle-http` writes it.

## Records and other APIs

```mermaid
flowchart TB
    handler[Handler]
    store[rattle-store]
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

`Store` is in [rattle-store](https://github.com/jtrefry/rattle-store), and each place to keep records is a library of its own. The API picks one when it is built. `Remote`, in `rattle-axum`, is the typed client for another JSON API.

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
rattle-crypto
rattle-base
```

`MODULE.bazel` uses `local_path_override` for the compiler and for each sibling library.

## Publishing

Rattle has no official crate registry. Publish a library by tagging a GitHub release, such as `v0.1.0`. Consumers depend on that git revision with Bazel. Local development keeps using sibling paths.

See [patterns.md](patterns.md) for the coding rules.
