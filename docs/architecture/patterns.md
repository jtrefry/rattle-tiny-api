# Patterns

The compiler checks what it can: who may call a route, that a route can run, and that nothing panics. Write ordinary code, and keep it that way when you add to the framework.

## An API

- List routes in `routes!`. The comment on a route is its documentation. Say `public` only when strangers may call it.
- Write handlers as functions. They take extractors and return a type that becomes a response.
- Pull request data with `Path`, `Query`, `Json`, and `State`.
- Return `Result<Json<T>, HttpError>` from handlers. Do not build JSON text by hand.
- Derive `Schema` on every JSON type.
- Start each handler with `ApiKey(me): ApiKey`, and keep what belongs to `me` in a folder of that name.
- Keep records with `rattle-store`. Read and then write in one `change`.
- Start with `#![never_panics]`, and start the server with `tiny_api::run`.

## The framework

- One module for each concern. Document each public item.
- A mistake an app can make should stop the build. If it cannot, make the safe way the default, and give the unsafe one a name to search for.
- Everything is proved never to panic. A trait object cannot carry that promise, so use an enum or a generic.
- Settings, timeouts, limits, request IDs, logs, and keys belong here, so that no app can forget them. What only some APIs need belongs in a library of its own.

## Crate layout

Use the same layout in every repo: `src/`, `specs/`, `proofs/`, `BUILD.bazel`, `MODULE.bazel`.

Keep modules small, one concern per file. Document each public item.

Prefer pure functions for parse, encode, routing, and JSON so tests need no sockets.

## Errors

Return `Result` from parse, IO, and handlers.

Map errors to HTTP status codes at the edge.

## Reads

Bound header size and body size. Reject oversized requests.

## State

Pass shared state through `State`. Keep request data on the request.

## Listen

Bind `BIND_ADDRESS`. Default to `127.0.0.1`, because the server speaks plain HTTP. A host that terminates HTTPS in front of the app, such as Cloud Run, sets `0.0.0.0`. Read `PORT`. Default to `8080`.

## Auth

Auth fails closed. A handler that does not start with its caller does not build, unless its route says `public`. Missing or bad keys get `401`, and so does a path that is not there.

## Tests

- Unit tests: `#[test]` functions, `#[cfg(test)]` modules, run with `rattle_test` in `BUILD.bazel`.
- A whole API: `axum::call(&app, &request)`, and no network. `rattle-axum` tests the network part.

Every public function and every route gets a test. A change is done when `bazel test` passes.

## Style

Use the Rust dialect. Use Bazel. Start each source file with `SPDX-License-Identifier: MIT`. Put no copyright notice of our own on anything, and keep every notice of an outside project.

Keep libraries minimal. Leave names and layout ready to grow toward the matching Axum crates.

Public APIs grow by addition. Keep the first slice small and leave names stable.
