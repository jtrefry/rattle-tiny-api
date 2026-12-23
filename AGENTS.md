# Agent notes

- This repo is a generic API framework. Never add app-specific routes, records, or rules, such as game logic. Those belong in the app's own repo. Do not add a sample app here either.
- Develop on the Linux VM. Build and run there.
- Work on a branch. Commit and push only when asked.
- One change at a time. Leave a working framework.
- Follow Axum names where the two do the same thing: handlers, extractors, `State`. Routes are one `routes!` table.
- The library is proved never to panic. Do not add `proved = False` outside tests, or a trait object, which cannot carry the promise.
- Keep libraries minimal. Leave names and layout ready to grow toward the matching Axum crates.
- Put reusable parts in `rattle-http`, `rattle-axum`, and `rattle-postgres`.
- Use the Rust dialect, Bazel, and MIT headers: copyright 2026 James Trefry.
- Return `Result` from parse, IO, and handlers. Map errors to HTTP responses.
- Bound header and body reads. Share state through `State`. Listen on `BIND_ADDRESS`, default `127.0.0.1`, and `PORT`, default `8080`.
- Write unit tests and integration tests. A change is done when `bazel test` passes.
- When a goal is done, update the README progress count, percent, and checklist.
- Mermaid diagrams: leave the theme unset. Use `fill:none`, stroke only, and no label `color`.
- Local Bazel builds use sibling clones under the parent folder. Publish a library with a git tag. Rattle has no official crate registry.
- Read `docs/architecture/` for diagrams and patterns. Read `docs/plans/libraries.md` for the library plan.
