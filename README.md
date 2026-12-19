# Rattle Tiny API

A small HTTP API written in [Rattle](https://github.com/anthropics/rattle). Axum is the guide for the shape: routes, handlers, extractors, and a `serve` entry point.

This repository starts with the project goals. The code lands one pull request at a time.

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

## License

MIT License. See [LICENSE](LICENSE).
