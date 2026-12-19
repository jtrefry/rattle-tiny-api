# Rattle Tiny API

A small HTTP API written in [Rattle](https://github.com/anthropics/rattle). Axum is the guide for the shape: routes, handlers, extractors, and a `serve` entry point.

This repository starts with the project goals. The code lands one pull request at a time.

## Goals

- Build a functional API that can serve requests, call other APIs, use a database, and read and write the file system.
- Follow Axum’s interface as the design guide.
- Keep dependencies minimal. Use Rattle and its standard library.
- Favor efficiency and speed in the server, the handlers, and the build.
- Make the code easy for an AI to extend.
- Use clean, documented software patterns.
- Publish an OpenAPI specification.

## Approach

Each change should leave a working server. Start with a health route, then add the router, the task store, OpenAPI, and an outbound HTTP client.

The first version runs on x86-64 Linux, the current Rattle target. It speaks HTTP and keeps data in a file-backed store. Later pull requests can add a database client and more routes.

## License

MIT License. See [LICENSE](LICENSE).
