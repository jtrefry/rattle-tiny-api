# Reference

## What the framework provides

- `Config::from_env`, which reads the settings below. One that cannot be used stops the start. `setting(name, other)` reads one of your own
- `Api`, which your state implements: its name, its version, its `config`, and `ready`, which says whether it can work
- `ApiKey(name)`, the first argument of a handler: who holds the key that the request came with. The name has only letters, digits, `-` and `_`, so it is safe as a folder of records. Without a good key the answer is `401`
- `Keys::parse("ana:KEY,ben:KEY")`, the same keys in a test
- `run`, which listens on `BIND_ADDRESS` and `PORT`, serves until `SIGINT` or `SIGTERM`, then lets open requests finish
- `routes!`, where a handler starts with its caller unless its route says `public`, with `/health`, `/ready`, and `/openapi.json` built in. The last is an OpenAPI 3.1 document made from the handlers' types, and needs a key. To show it to everybody, add `GET "/docs.json" public => tiny_api::document::<App>`
- Checks of your own before every call: `routes! { App, [limit] { ... } }`, such as the one in `rattle-rate-limit`
- A stranger gets `401` for every path that is not public, whether there is such a route or not
- `HasKeys`, for a site on `rattle-web` that has a few routes for programs: implement it on the site's state, and start those handlers with `ApiKey`
- `axum::HttpError` for `{"error":"..."}` answers, such as `HttpError::not_found("no such note")`
- `axum::Remote`, a typed client for another JSON API
- `axum::call(&app, &request)`, which answers a request in a test, with no network
- Request IDs on `x-request-id`, a request log on stderr, Bearer keys, size limits, a whole-request deadline, a connection cap, and HEAD on GET routes, all from `rattle-axum`

## Settings

They come from the environment:

- `BIND_ADDRESS`, default `127.0.0.1`, so only this machine can connect. The server speaks plain HTTP. Set `0.0.0.0` only where something in front of it terminates HTTPS and a firewall or private network blocks direct access
- `PORT`, default `8080`
- `MAX_HEADER_BYTES`, default `8192`
- `MAX_BODY_BYTES`, default `1048576`
- `REQUEST_TIMEOUT_MS`, default `30000`. Deadline for reading one request, and the idle wait between keep-alive requests
- `MAX_CONNECTIONS`, default `256`. Extra connections get `503`
- `API_KEYS`, as `NAME:KEY,NAME:KEY`. A key has at least 16 characters: make one with `openssl rand -hex 32`. Empty means that only public routes answer. To change a key, add the new one under the same name, and remove the old one when nobody uses it

## Records

The framework has no store of its own, so an API without records does not carry one. Add [rattle-store](https://github.com/jtrefry/rattle-store), and with it [rattle-store-files](https://github.com/jtrefry/rattle-store-files) or [rattle-store-postgres](https://github.com/jtrefry/rattle-store-postgres). `examples/notes` shows how, with files in `DATA_DIR`. In a test, use `Store::memory()`.

## Test

```
bazel test //:tiny_api_test //:notes
```

## Cloud Run

Build the API's x86-64 Linux binary, copy it next to this repo's `Dockerfile`, and build the image:

```
cp bazel-bin/my_api my_api
docker build --platform linux/amd64 --build-arg BINARY=my_api -t my-api .
```

The image runs as an unprivileged user. Cloud Run terminates HTTPS and forwards HTTP to the container. The image sets `BIND_ADDRESS=0.0.0.0`, which Cloud Run needs. A Cloud Run image of your own must set it too. A container's disk does not last, so keep records that matter in PostgreSQL.

## CI

GitHub Actions runs `bazel test //:tiny_api_test //:notes` on `ubuntu-24.04`, with a read-only token.

The job checks out Rattle at commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`, installs the prebuilt compiler from the [`rattle-3237c14`](https://github.com/jtrefry/rattle-tiny-api/releases/tag/rattle-3237c14) release, and checks SHA-256 `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`. Sibling library clones come from GitHub, each pinned to a commit on its `main` branch. `scripts/pins.py update` moves every pin to its library's current `main`, and `scripts/pins.py check` says in seconds whether the pinned commits fit together. CI runs the check before it builds. If a hosted runner runs out of memory or disk, move the job to a self-hosted runner on the build VM.

## Publishing

Rattle has no official crate registry. Publish a library by tagging a GitHub release, such as `v0.1.0`. Consumers depend on that git revision with Bazel. Local builds use sibling clones.
