<p align="center">
  <img src="docs/brand/banner.jpg" width="100%" alt="Rattle Tiny API: Describe the API. Let AI write it. Let the compiler check it. The picture is of Stardust, a violet rattlesnake under a meteor shower.">
</p>

<h1 align="center">Rattle Tiny API</h1>

<p align="center">
  <b>Describe the API. Let AI write it. Let the compiler check it.</b><br>
  An open source API framework for <a href="https://github.com/anthropics/rattle">Rattle</a>, designed for building with AI coding agents.
</p>

<p align="center">
  <a href="https://github.com/jtrefry/rattle-tiny-api/actions/workflows/test.yml"><img src="https://github.com/jtrefry/rattle-tiny-api/actions/workflows/test.yml/badge.svg?branch=main" alt="Tests"></a>
  <img src="https://img.shields.io/badge/never_panics-proved-12a071" alt="Never panics: proved">
  <img src="https://img.shields.io/badge/status-research_preview-orange" alt="Status: research preview">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="License: MIT"></a>
</p>

<p align="center">
  <a href="#a-whole-api">See a whole API</a> · <a href="https://rattletrail.com"><b>Play the showcase</b></a> · <a href="#try-it">Try it</a> · <a href="docs/reference.md">Reference</a> · <a href="llms.txt">For AI agents</a>
</p>

---

The API your AI wrote works. But is every route behind a key? Can a strange request crash it? Do the docs match the code?

With Rattle Tiny API you do not have to go looking:

- **Closed unless you open it.** Every route needs an API key, unless it says `public` right there in the table of routes. Each key has a name, so your code knows who is calling.
- **Proved never to panic.** One line, `#![never_panics]`, has the compiler prove that nothing in your API can panic, or refuse to build it. It is a proof, not a lint or a test.
- **Docs that cannot drift.** Your types and comments *are* the OpenAPI 3.1 document, served at `/openapi.json`.

## A whole API

```rust
#![dialect(Rust)]
#![never_panics]

use std::io;
use std::path::Path as FilePath;
use std::process::ExitCode;
use std::sync::Arc;

use json::{FromJson, Schema, ToJson};
use store::{Folder, Store};
use store_files::Files;
use tiny_api::axum::{self, FromForm, HttpError, Json, Path, Query, State};
use tiny_api::{routes, run, setting, Api, ApiKey, Config};

#[derive(Clone)]
struct App {
    config: Arc<Config>,
    store: Arc<Store<Files>>,
}

impl Api for App {
    const TITLE: &'static str = "Notes";
    const VERSION: &'static str = "1.0.0";

    fn config(&self) -> &Config {
        &self.config
    }

    fn ready(&self) -> io::Result<()> {
        self.store.ready()
    }
}

#[derive(FromJson, ToJson, Schema)]
struct Note {
    /// Plain text.
    text: String,
}

#[derive(FromForm)]
struct Page {
    /// The last id of the page before.
    after: Option<String>,
}

/// Everybody has a folder of their own.
fn notes_of(who: &str) -> io::Result<Folder> {
    Folder::root().folder("notes")?.folder(who)
}

fn notes(ApiKey(me): ApiKey, State(app): State<App>, Query(page): Query<Page>) -> Result<Json<Vec<(String, Note)>>, HttpError> {
    Ok(Json(app.store.list(&notes_of(&me)?, &page.after.unwrap_or_default(), 100)?))
}

fn note(ApiKey(me): ApiKey, State(app): State<App>, Path(id): Path<String>) -> Result<Json<Note>, HttpError> {
    app.store.get(&notes_of(&me)?.key(&id)?)?.map(Json).ok_or_else(|| HttpError::not_found("no such note"))
}

fn save(ApiKey(me): ApiKey, State(app): State<App>, Path(id): Path<String>, Json(note): Json<Note>) -> Result<Json<Note>, HttpError> {
    let key = notes_of(&me)?.key(&id)?;
    app.store.change(|change| change.put(&key, &note))?;
    Ok(Json(note))
}

fn delete(ApiKey(me): ApiKey, State(app): State<App>, Path(id): Path<String>) -> Result<&'static str, HttpError> {
    let key = notes_of(&me)?.key(&id)?;
    app.store.change(|change| {
        if change.get::<Note>(&key)?.is_none() {
            return Err(HttpError::not_found("no such note"));
        }
        change.remove(&key);
        Ok("deleted")
    })
}

routes! { App {
    /// My notes, 100 at a time
    GET "/notes" => notes,
    /// Read a note
    GET "/notes/{id}" => note,
    /// Write a note
    PUT "/notes/{id}" => save,
    /// Delete a note
    DELETE "/notes/{id}" => delete,
} }

fn start() -> io::Result<()> {
    let config = Arc::new(Config::from_env()?);
    let files = Files::open(FilePath::new(&setting("DATA_DIR", "data")))?;
    run(App { config, store: Arc::new(Store::new(files)) })
}

fn main() -> ExitCode {
    axum::exit(start())
}
```

That is all of it, and CI builds it on every change. In about 100 lines you have:

- listing, reading, writing, and deleting notes, where nobody sees another's
- API keys on every route, compared in constant time
- requests checked against your types, with answers such as `$.text: expected a string`
- `/health`, `/ready`, and a complete `/openapi.json`
- request IDs, logs, size limits, timeouts, a connection cap, and a clean shutdown

## Why build with this when AI writes the code

Coding agents are good at features and bad at remembering, every single time, the detail that was not in the prompt. So the details are not left to memory:

| What is easy to forget | What happens here |
|---|---|
| Protecting a route | **Does not build** unless its handler starts with its caller. Opening it takes the word `public` |
| An index out of range, an overflow, an `unwrap` | **Does not build** under `#![never_panics]` |
| A route that an earlier route hides | **Does not build** |
| Checking the request body | Bad input gets `400` or `422`, naming the field, before your handler runs |
| Updating the API docs | Made from the handlers' own types |
| A crash halfway through a save | All of it is saved or none of it, however many records it has |
| Limits on size, time, and connections | On from the start, and set by environment variables |
| Hiding error details | Every error is `{"error":"..."}` with the words you chose |

It is small enough for an agent to hold in its head: a table of routes, plain functions, and your own state. You add only what you use: the records above are in [rattle-store](https://github.com/jtrefry/rattle-store), which keeps them in files or in PostgreSQL, and an API without records does not carry it. The names follow Rust's [axum](https://docs.rs/axum), so agents and people who know it feel at home.

## Used by a real app

[![A hiker on a forest path at a coiled golden rattlesnake, with a red ring that shows how far it can bite.](https://raw.githubusercontent.com/jtrefry/rattle-trail/main/docs/images/trail.jpg)](https://rattletrail.com)

**[Play it now](https://rattletrail.com)**, free in your browser. [Rattle Trail](https://github.com/jtrefry/rattle-trail), a multiplayer 3D game, is the showcase for this framework. It keeps its accounts, passkeys, scores, and collectible snakes in an API built on this framework. That API has 20 routes of its own in a 1 MB program, and is proved never to panic from `main` down.

## Try it

Rattle builds on x86-64 Linux. You need `git`, `curl`, and [Bazelisk](https://github.com/bazelbuild/bazelisk) installed as `bazel`. The compiler and the libraries sit side by side in one folder:

```sh
mkdir rattle-dev && cd rattle-dev
git clone https://github.com/anthropics/rattle
git -C rattle checkout 3237c1496bb7566637d2bacf51c67d8c984d4e56
for name in base http json crypto axum store store-files tiny-api; do git clone https://github.com/jtrefry/rattle-$name; done

# A prebuilt compiler, so you need not bootstrap it
mkdir -p rattle/rattle/build
curl -fsSL -o rattle/rattle/build/rattle https://github.com/jtrefry/rattle-tiny-api/releases/download/rattle-3237c14/rattle
echo "f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0  rattle/rattle/build/rattle" | sha256sum -c
chmod +x rattle/rattle/build/rattle
```

Then run the program above:

```sh
cd rattle-tiny-api && bazel build //:notes
export KEY=$(openssl rand -hex 32)
API_KEYS=me:$KEY bazel-bin/notes
```

And talk to it from another terminal, with the same `KEY`:

```sh
curl -X PUT localhost:8080/notes/1 -H "Authorization: Bearer $KEY" \
  -H 'Content-Type: application/json' -d '{"text":"Hello"}'
curl localhost:8080/notes/1 -H "Authorization: Bearer $KEY"
curl localhost:8080/openapi.json -H "Authorization: Bearer $KEY"  # the docs
curl localhost:8080/notes/1  # refused: no key
```

The first build also checks the proofs of the standard library and every library here, which takes 10 minutes or more. Later builds reuse them.

To start your own, copy `examples/notes`, `proofs/Lib.antt`, and the `notes` rule in `BUILD.bazel`.

## Give it to your AI

Paste this into Claude Code, Cursor, or any coding agent, on a machine set up as above:

```text
Build me an API for [your idea] with Rattle Tiny API, in a new folder beside
rattle-tiny-api. First read ../rattle-tiny-api/llms.txt, and start from
../rattle-tiny-api/examples/notes. Keep #![never_panics] at the top. When the
build refuses something, fix the code, and never remove the check. List any
route you mark `public`, and why. Test it with curl.
```

## How it fits together

Your API is built on this framework, and the framework on small libraries: [see the map](https://github.com/jtrefry/rattle-framework/blob/main/docs/dependencies.md).

The API speaks HTTP. Something in front of it, such as Cloud Run or Caddy, speaks HTTPS. A `Dockerfile` for [Cloud Run](docs/reference.md#cloud-run) is here.

## Read this before you ship

- **Rattle is a research preview.** Anthropic says it is not maintained, not security audited, and should not be used in production. The same goes for this framework. Use it to learn, to prototype, and to see where this is going.
- **What is proved:** memory safety, and that your code cannot panic. The rest is tested, not proved. Builds that skip the proofs (`proved = False`) promise neither.
- **No TLS.** The server needs a proxy for HTTPS, and it cannot call HTTPS addresses.
- **A key opens every route.** What its holder may see there is your API's rule to write. A folder for each, as above, is the simplest.
- **Running out of memory** still ends the process, so run it under something that restarts it.
- **The server needs x86-64 Linux.**

## The family

This framework is built from small libraries, each with one job, so that an app carries only what it uses. [rattle-framework](https://github.com/jtrefry/rattle-framework) has the goals, [every library](https://github.com/jtrefry/rattle-framework/blob/main/docs/dependencies.md) and how they fit together, and [what you can use today](https://github.com/jtrefry/rattle-framework/blob/main/docs/features.md). The showcase is [Rattle Trail](https://github.com/jtrefry/rattle-trail), a multiplayer 3D game: [play it now](https://rattletrail.com).

[Goals and progress](docs/goals.md): 15 of 16 done. Next are tagged releases. To work on the framework itself, start with [AGENTS.md](AGENTS.md) and [the architecture](docs/architecture/README.md).

The snake at the top is Stardust, one of the rare ones to be found in [Rattle Trail](https://github.com/jtrefry/rattle-trail).

If the idea of a compiler that reviews your AI's work appeals to you, a star helps other people and their agents find it.

MIT License. See [LICENSE](LICENSE). An independent project, not affiliated with Anthropic.
