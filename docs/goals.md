# Goals

15/16 goals complete (94%)

- [x] 1. Serve HTTP with a health route
- [x] 2. Routes, handlers, extractors, responses, state
- [x] 3. Config, structured errors, size limits, timeouts
- [x] 4. Request log and request ID
- [x] 5. File system and a file-backed store, now in `rattle-store-files`
- [x] 6. OpenAPI specification
- [x] 7. Bearer API keys on protected routes
- [x] 8. Database, now in `rattle-store-postgres`
- [x] 9. Call other APIs over HTTP
- [x] 10. Graceful shutdown and readiness
- [x] 11. Host on Cloud Run with HTTPS
- [x] 12. Export the framework as a library target other API repos depend on
- [x] 13. Remove the sample app routes from the framework
- [x] 14. Add generic store operations: list and delete, now in `rattle-store`
- [x] 15. Document how to build a new API on the framework
- [ ] 16. Tag a release that API repos can pin

The goals that all the repos share are in [rattle-framework](https://github.com/jtrefry/rattle-framework/blob/main/docs/goals.md). This page is the progress of this one.

Standing rules for every change:

- Follow Axum's interface where the two do the same thing.
- Keep everything generic. App-specific routes, records, and rules belong in the app's repo.
- Use clean, documented software patterns.

Implement in this order:

1. Serve HTTP on x86-64 Linux, with a health route and a `serve` entry point.
2. Add routes, handlers, extractors, responses, and shared state.
3. Load config, return structured errors, and enforce request size limits and timeouts.
4. Log requests and attach a request ID.
5. Read and write the file system, with a file-backed store.
6. Publish an OpenAPI specification.
7. Require Bearer API keys on protected routes.
8. Connect to a database.
9. Call other APIs over HTTP. Outbound HTTPS is unavailable until TLS exists.
10. Shut down gracefully and expose readiness.
11. Host the API on GCP Cloud Run with HTTPS.
12. Export the framework as a Bazel library target, so another API repo can depend on it instead of copying it.
13. Remove the sample app routes, so the framework holds only generic code.
14. Add `list` and `delete` to `Store`, for files, memory, and PostgreSQL.
15. Write a guide for building a new API on the framework: wiring config, a store, routes, auth, and OpenAPI.
16. Tag a GitHub release that API repos can pin with Bazel.
