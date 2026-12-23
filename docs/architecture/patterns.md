# Patterns

Follow Axum. Use SOLID inside that shape. Keep ports in this framework and protocol adapters in the library repos.

## Axum shape

- Build a `Router`. Attach routes with `get`, `post`, `put`, and `delete`.
- Write handlers as functions. Handlers take extractors and return a type that becomes a response.
- Pull request data with `Path`, `Query`, `Json`, and `State`.
- Share app state with `State`, given to `tiny_api::router`.
- Return `Result<Json<T>, HttpError>` from handlers. Do not build JSON text by hand.
- Derive `Schema` on every JSON type. Types and `.doc(...)` make the OpenAPI document.
- Start the server with `tiny_api::run`.
- Add cross-cutting work as middleware: limits, timeouts, request ID, logs, Bearer check.

Use the same names as Axum when the Rattle API can match them.

## SOLID

- Single responsibility: one module for parse, one for routing, one for a handler’s job.
- Open/closed: add a route, extractor, or middleware. Leave `serve` closed.
- Liskov substitution: any handler or extractor that meets the trait can stand in for another.
- Interface segregation: small traits such as extract-from-request and convert-to-response.
- Dependency inversion: handlers take `State` and traits. An API picks the file or PostgreSQL store at startup with `open_store`.

## Ports and adapters

A port is a trait this framework owns, such as a store or a clock.

An adapter is the code that talks to HTTP, JSON, files, or PostgreSQL.

- Ports stay in this framework.
- The file and PostgreSQL store adapters stay in this framework.
- `rattle-http` is the HTTP adapter library: server parse and write, plus the outbound client.
- `rattle-axum` is the HTTP driving adapter: `serve`, router, handlers.
- `rattle-postgres` is the database adapter library.
- HTTP handlers call the ports through `State`.
- Unit tests use a fake adapter. Integration tests use the real file, database, or HTTP adapter.

Keep the first version small. Add a port when a second adapter or a unit test needs it.

## Crate layout

Use the same layout in every repo: `src/`, `specs/`, `proofs/`, `BUILD.bazel`, `MODULE.bazel`.

Keep modules small, one concern per file. Document each public item.

Prefer pure functions for parse, encode, routing, and JSON so tests need no sockets.

## Errors

Return `Result` from parse, IO, and handlers.

Map errors to HTTP status codes at the edge. A bad request must not panic the server.

## Reads

Bound header size and body size. Reject oversized requests.

Goal 1 can use fixed caps. Goal 3 makes them config.

## State

Pass shared state through `State`. Keep request data on the request.

## Listen

Bind `BIND_ADDRESS`. Default to `127.0.0.1`, because the server speaks plain HTTP. A host that terminates HTTPS in front of the app, such as Cloud Run, sets `0.0.0.0`. Read `PORT`. Default to `8080`.

## Auth

Auth fails closed. Every route needs a key unless `.public()` follows it. Missing or bad Bearer keys get `401`.

## Tests

- Unit tests: `#[test]` functions, `#[cfg(test)]` modules, run with `rattle_test` in `BUILD.bazel`.
- IO tests: a `#[test]` with `io` clauses can open files or sockets.
- Integration tests: start the server on a free port, send a request, check the response, then stop.

Every public function gets a unit test. Every served route gets an integration test. A change is done when `bazel test` passes.

## Style

Use the Rust dialect. Use Bazel. Put MIT headers on source files: copyright 2026 James Trefry.

Keep libraries minimal. Leave names and layout ready to grow toward the matching Axum crates.

Public APIs grow by addition. Keep the first slice small and leave names stable.
