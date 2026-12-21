---
description: A native or cpython space as a server - its endpoints over HTTP, stream endpoints, the calls it answers at once, who is calling, where signing in and paths of their own (@restspec) are, limits (@limit), scheduled functions (@schedule), jobs (@job, flow and wait) and the server's limits.
keywords#environment-variables: JAC_<APP>_LISTEN
keywords#scheduled-functions-schedule: JAC_TICKS_OFF, @schedule
keywords#who-is-calling: session
keywords#streams: stream endpoint, event stream
keywords#jobs-job: @job
keywords#limits-limit: @limit
---
# Serving a space

An app whose spaces have no `entry` is a server, and so is one whose program calls `serve()`
([An app's program](hosts.md#an-apps-program)). It listens on one address and serves:

- each endpoint of the spaces it runs, at a URL made from its space, module and name;
- the functions given paths of their own with `@restspec` ([Paths of their own](routes.md));
- signing in and out, as the project's auth plugin has it ([Signing in](signing-in.md));
- the bytes of the files it keeps, and those a caller sends it ([Files](files.md#the-apps-__jacfiles));
- the pages of the browser spaces it serves ([Pages](pages.md));
- and its scheduled functions, when they are due.

Nothing here is generated per project. What a module says of its functions is read by `stdjac`,
library code compiled into the app, and what carries each thing out is a
[plugin](plugins.md) the project may replace without changing a module:

| What a module says | The abstraction | Its standard plugin |
|---|---|---|
| A call from outside, and a call to another app | `transport` | `http`: HTTP, with JSON |
| `:prot`, the caller's `root` | `auth` | `accounts`: usernames and passwords |
| `@limit`, `consume_limit` | `limits` | `memory_limits`: counts in the program's memory |
| `@schedule` | `schedule` | `loop_schedule`: the thread that listens runs each when it is due |
| `@job`, `flow`, `wait` | `jobs` | `process_jobs`: a copy of the program for each |
| `File`, `@accepts` | `files` | `local_files`: a directory of the app's data ([Files](files.md)) |

This page describes a server with the standard plugins. A `native` space and a `cpython` space
serve identically; a `node` space serves a subset ([Hosts](hosts.md)).

The HTTP server runs calls on a pool of workers so that another worker can answer while one waits
([Calls at once](#calls-at-once)).

## The shortest server

`archwire.jac`:

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph spaces {
    space api: native { notes; }

    app api { run api; }
}
```

`notes.jac`:

```jac
"""The notes callers add, a greeting, and a signed-in caller's own notes."""

node Note {
    has text: str;
}

def:pub greet(name: str, punct: str = "!") -> str {
    return "hello " + name + punct;
}

walker:pub AddNote {
    has text: str;

    can add with Root entry {
        here ++> Note(text=self.text);
        report [n.text for n in [here --> [?:Note]]];
    }
}

walker:prot MyNotes {
    can show with Root entry {
        report [n.text for n in [here --> [?:Note]]];
    }
}
```

```sh
neojac run api
```

```text
listening on http://127.0.0.1:8000/
```

The address is `127.0.0.1:8000` unless `JAC_<APP>_LISTEN` says otherwise
(`JAC_API_LISTEN=0.0.0.0:8080`; port `0` lets the system choose, and the line printed says which).
An address it can't listen on is said in one line, with the system's reason, and the app stops
with status 1 before it opens its data: one another program listens on, a port this user may not
take, an address that is not this machine's, a host name that doesn't resolve, a value that is not
a host and a port.

```text
api can't listen on 127.0.0.1:8000: Address already in use. To listen elsewhere, start it with JAC_API_LISTEN=<host>:<port>.
```

## Endpoints

Which functions and walkers are endpoints, and who may call each, is decided by access tags:
[Crossings](crossings.md) has the rules. Each endpoint is a `POST`:

| Endpoint | URL | Body |
|---|---|---|
| A function | `/__jac/call/<space>/<module>/<name>` | `{"args": {<parameter>: <value>, ...}}` |
| A walker | `/__jac/spawn/<space>/<module>/<name>` | `{"fields": {<field>: <value>, ...}}` |

`<module>` is the module's dotted name (`core.orders`). An empty body means no arguments.

```sh
curl -X POST http://127.0.0.1:8000/__jac/call/api/notes/greet -d '{"args": {"name": "jac"}}'
```

```text
{"ok": true, "data": "hello jac!"}
```

```sh
curl -X POST http://127.0.0.1:8000/__jac/spawn/api/notes/AddNote -d '{"fields": {"text": "milk"}}'
```

```text
{"ok": true, "data": {"fields": {"text": "milk"}, "reports": [["milk"]]}}
```

A spawn runs the walker on the caller's root and answers with the walker as the walk left it: its
fields and its reports.

### Arguments

Arguments are given by name and decoded as their parameters' types
([what crosses](crossings.md)):

- one left out takes its default;
- `null` is `None` for a parameter whose type admits `None` (`n: int | None`), and refused for
  any other (`plain: .n: expected an int, got None`);
- a missing one, an unknown one or one of the wrong type is refused, never coerced or dropped;
- `args` that is not a JSON object is refused (`the arguments are not a JSON object of them by
  name`).

### Replies

Every reply but a [stream](#streams)'s is JSON: `{"ok": true, "data": ...}` or
`{"ok": false, "kind": ..., "detail": ...}`.
A function that returns nothing (`-> None`) answers `{"ok": true, "data": null}`. Scheduling a
function ([below](#scheduled-functions-schedule)) does not stop it being an endpoint: it is called as
any other.

| Status | `kind` | When |
|---|---|---|
| 200 | | The call returned |
| 400 | `rejected` | The body is not JSON, or the arguments do not fit: `greet: no parameter 'nam'`, `greet: .name: expected a str, got 3`, `greet: missing field 'name'` |
| 401 | `rejected` | A `:prot` endpoint, and no signed-in caller |
| 403 | `rejected` | An untagged endpoint, and no deployment key: `an internal endpoint` |
| 404 | `failed` | No such endpoint |
| 409 | `conflict` | What the call changed in the graph, other instances of the app changed first, each of the 4 times it ran ([An app's data](data.md#several-instances-on-one-store)) |
| 500 | `failed` | The endpoint raised. The reply says only `<name> failed`; the exception is printed on the server's output, followed by the calls it passed through, outermost first, each a file, a line and a function (`  svc.jac:12, in greet`). |

A request that is not a `POST` to an endpoint, a `restspec` route, a file's bytes or a served
page's file is `404 not found`. The server never serves files from the directory it runs in.

### Streams

A function endpoint whose result type is `Iterator[T]` or `Generator[...]`, or an `async def`
endpoint whose result type is `AsyncIterator[T]` or `AsyncGenerator[...]`, is a **stream**: the
server sends each item as the function makes it, in the reply to the one request.

```jac
import time;

obj Step {
    has n: int,
        text: str;
}

def:pub steps(count: int) -> Iterator[Step] {
    for n in range(1, count + 1) {
        time.sleep(0.5);
        yield Step(n=n, text=f"step {n} of {count}");
    }
}
```

```sh
curl -N -X POST http://127.0.0.1:8000/__jac/call/api/work/steps -d '{"args": {"count": 3}}'
```

```text
data: {"n": 1, "text": "step 1 of 3"}

data: {"n": 2, "text": "step 2 of 3"}

data: {"n": 3, "text": "step 3 of 3"}

event: end
data: {}

```

The request is the one every function endpoint takes. The reply is 200 with
`Content-Type: text/event-stream` and no `Content-Length`: events, each ended by a blank line,
until the server closes the connection.

| Event | Sent |
|---|---|
| `data: <JSON>` | For each item, as the function yields it: the item as JSON, by its type ([what crosses](crossings.md#what-crosses-and-in-what-form)) |
| `event: end` and `data: {}` | After the last item |
| `event: error` and `data: {"ok": false, "kind": ..., "detail": ...}` | Where the function raised, in place of the items it did not make. `kind` and `detail` are a failed call's: `failed` and `steps failed`, the exception printed on the server's output |
| `: still here` | After 15 seconds in which the stream sent nothing. It is a comment, which a reader passes over |

- **A call refused before the stream starts** is answered as any call is, with the JSON reply and
  its status: 401 or 403 by the endpoint's access tag, 400 for arguments that do not decode
  (`steps: .count: expected an int, got 'x'`).
- **Each item's type is sendable**, as a result's is: E1308 names the item's type.
- **What a stream changed in the graph is written when it ends**, and where it calls `commit()`
  ([An app's data](data.md#when-the-graph-is-written)). A stream that raises writes nothing of its
  own.
- **A stream whose client has gone is closed where it paused.** The server finds out when it next
  sends the client an event, and closes the endpoint's generator: `GeneratorExit` is raised at
  its `yield`, so its `finally` blocks and its `with` statements run
  ([Generators](../language/generators.md#closing-a-generator)), and what it changed in the
  graph is written, as a call's that returned is. The code after that `yield` does not run.
- **A stream has no reply to give a `restspec` route**: a request for a route whose function is a
  stream is answered 400 (`ticks: ticks is a stream: its items are read as they come`) ([Paths of their own](routes.md)).
- **How another space reads a stream** is on [Crossings](crossings.md#calling-a-stream): a native
  or cpython caller with `for`, a page with `async for`.

A `node` space, and a `cpython` space that a native app runs in its own process, have stream
endpoints too ([Hosts](hosts.md)).

### Who is calling

A request carries its caller in two headers:

| Header | Carries |
|---|---|
| `Authorization: Bearer <token>` | A session's token: the caller is that account |
| `x-jac-key: <key>` | The deployment's key (`JAC_DEPLOY_KEY`): the caller is one of the project's own programs |

Inside an endpoint, `root` is the caller's own root. With no signed-in caller, reading `root` raises
and the call fails; `root.shared` is the root for data that belongs to no one caller
([An app's data](data.md)).

`caller()`, imported from `stdjac`, is who the call is from, as the app's `auth` plugin named them
when they signed in: the same name in the endpoint, in a walker it spawns, at a [path of its
own](routes.md), in every function it calls, and in a stream from its first item
to its last, and in a call it makes of a space the app runs in its own process. It is `""` for a
call that carries no session's token (a `:pub` endpoint called with none, or one of the project's
own programs calling with the deployment's key alone), and outside a call: in a
[scheduled function](#scheduled-functions-schedule), and in the entry's code. A space of a native
or a cpython host has it; another host's module that imports it is E5090.

An endpoint turns a caller away by raising `RemoteRejected`, also imported from `stdjac`, with the
reason as its `detail`. The call is answered 401, `rejected`, with that reason, and the caller's
call raises `RemoteRejected` with it, in a page as in a program:

```jac
import from stdjac { RemoteRejected, caller }

glob authors: dict[str, str] = {};

def:prot remove_post(id: str) -> str {
    if authors.get(id, "") != caller() {
        raise RemoteRejected(detail="only the post's author removes it");
    }
    del authors[id];
    return "removed";
}
```

## Calls at once

The listener reads incoming requests, runs timers and sends keepalives.
Each HTTP call uses one worker until the reply finishes, including the last event of a stream.
The worker can then take another request.

- **At most 256 calls run at once.** Further calls wait for a worker. Once 512
  calls are running or queued, the server responds to new requests with HTTP 503.
- **Calls can run concurrently.** A handler can overlap another call during a wait
  or while computing on independent data. Follow the
  [sharing rules](../library/threading.md#how-threads-share-data) for state that
  more than one call uses.
- **`root` and the caller are the call's thread's.** Calls answered at once each have their own
  caller, and a thread a call starts (`threading.Thread`, and in a native space its
  [tasks](../language/async.md#tasks-flow-and-wait) and the threads of its
  [`flow for`](../language/flow-for.md) loops) works for the caller of the call that started
  it: `root` there is the same root.
- **Calls can reach the same graph and globals.** Use a shared handle for mutable
  data. In this example the availability check and decrement happen under the
  same guard, so two buyers cannot both take the last item.

```jac
import from threading { Shared }

obj Stock {
    has remaining: int = 3;
}

glob stock: Shared[Stock] = Shared[Stock](Stock());

def:pub sell -> bool {
    with stock as items {
        if items.remaining == 0 {
            return False;
        }
        items.remaining -= 1;
        return True;
    }
}
```

- **The graph's store and the accounts file are used by one thread at a time.** A program needs no
  lock of its own for them.
- **A write that another instance's got ahead of stops the calls that would start** until every
  call in flight has ended, and then runs those in flight again, each on what the other wrote
  ([Several instances on one store](data.md#several-instances-on-one-store)). A call that waits
  long holds them long; a call that calls its own server over HTTP meanwhile waits for its
  request's timeout. A call made from within a call (through a space the app runs in its process,
  or by a thread the call started) is part of that call, and never waits for it.
- **The loop** is the thread the program started on. It takes connections, reads each request and
  hands it to its call's thread, and runs [scheduled functions](#scheduled-functions-schedule) between
  requests. While a scheduled function runs, the calls already being answered go on, and no new
  request is read. It never waits for a refused write to be put back: a scheduled function due
  meanwhile runs at its next turn.

## Signing in

Who a caller is, and how one signs in, is the project's `auth` plugin's to say
([Plugins](plugins.md)). A module says only `:prot` and `root`, and a page only `sign_in()`.
Every serving app answers the routes of signing in under `/__jac/auth/`, whatever the plugin.

- [Signing in](signing-in.md) (`neojac docs apps/signing-in`): `sign_in()` and the other
  functions of a page, a page's own form, the routes, a program that shows no page, and checked
  addresses and new passwords.
- [The accounts plugin](accounts.md) (`neojac docs apps/accounts`): the standard plugin's
  usernames and passwords, its settings, signing in through GitHub and Google, and the mail an
  app sends.

## Limits: @limit

`@limit(uses, per=seconds)` before an endpoint lets each caller call it `uses` times in each `per`
seconds. A call past that is refused: 429 `rejected`, saying how long to wait, with a
`Retry-After` header.

```jac
@limit(5, per=900.0)
def:pub post(text: str) -> str {
    return "posted " + text;
}
```

- A signed-in caller's calls are counted for them, and a caller no one knows by the address they
  call from ([below](#the-address-a-caller-calls-from)).
- The program's own calls, and those of the deployment's other apps, are not counted.
- A function's route (`@restspec`) is counted with its endpoint.

### The address a caller calls from

A request's client is the address its connection came from. Behind a gateway that is the
gateway's, for every caller, and what is counted by client is then counted for everyone together:
the sign-in attempts of the `accounts` plugin, and a `@limit` for a caller no one knows.

The `http` transport is told the gateway in front of it by the one header that gateway writes each
request's client into, in `[transport.http]`:

```toml
[transport.http]
client_header = "x-envoy-external-address"
```

or `JAC_TRANSPORT_CLIENT_HEADER` where the program runs. A request's client is then the address
that header holds. A request that carries none, or more than one address under it, is its
connection's: the probe of whatever runs the program is such a request.

- **Name a header only the gateway can set:** one it writes over whatever a caller sent under that
  name. An Envoy that takes a connection's address for its client
  (`use_remote_address`) writes `x-envoy-external-address` so. `X-Forwarded-For` and `Forwarded`
  are not such headers: a caller writes what they like at their head, and each proxy on the way
  adds to them.
- **Name one only where nothing but the gateway reaches the server.** Whoever else reaches it says
  what client they like.

`consume_limit(scope, actor, limit, seconds)` counts something that is no endpoint's caller: it
returns 0 while `actor` is within `limit` uses of `scope` in `seconds`, else the seconds to wait.

```jac
import from stdjac { consume_limit }

with entry {
    print([consume_limit("mail", "amy", 2, 60) for i in range(3)]);
}
```

```output
[0, 0, 60]
```

What counts is the project's `limits` plugin. The standard one, `memory_limits`, counts in the
program's memory: two instances of an app count apart.

## A path of its own: @restspec

`@restspec` serves a function at a path the project chooses, beside its `/__jac/call/` URL: a
`robots.txt`, a JSON status, an HTML page, a path with parts that vary (`/orders/{id}`), or a
function that takes the whole request and gives a whole reply, a redirect or a cookie. It has a
page of its own: [Paths of their own](routes.md) (`neojac docs apps/routes`).

```jac
@restspec(method=HTTPMethod.GET, path="/status")
def:pub status -> dict[str, int] {
    return {"up": 1};
}
```

```sh
curl http://127.0.0.1:8000/status        # {"ok": true, "data": {"up": 1}}
```

## Scheduled functions: @schedule

`@schedule` has a server run a function every so many seconds.

```jac
glob beats: int = 0;

@schedule(interval=60.0)
def heartbeat {
    beats += 1;
}

def:pub beat_count -> int {
    return beats;
}
```

- The function takes no parameters and returns nothing. An `async def` is run to its end.
- It runs every `interval` seconds, the first time as the server starts. `interval` is a
  compile-time value.
- A scheduled function runs for no caller: `root` raises there, and `root.shared` and `allroots()`
  are what it has. What it changes in the graph is kept.
- One that raises is reported on the server's output, and runs again at its next turn.
- `JAC_TICKS_OFF` turns scheduled functions off where the server runs: `all`, or names separated
  by commas. A scheduled function's name is its module's and its own (`svc.heartbeat`), or its own
  alone.
- A program with an `entry` runs its scheduled functions once it calls `serve()`, and never if it
  does not.

The project's `schedule` plugin supplies timers to the listening loop. The standard
plugin, `loop_schedule`, checks which functions are due every 0.25 seconds. It uses a
monotonic clock, so a change to the system clock does not shift the schedule. A slow
function delays the next check. Missed intervals do not queue extra calls.

## Jobs: @job

A **job** runs work apart from the server and its graph. Use one for long computations
that need their own process. `@job` marks the function, `flow` starts it, and `wait` takes its result
([Tasks](../language/async.md#tasks-flow-and-wait)).

<!-- example: not checked: a job is declared in a module other than the one a program starts at -->
```jac
@job
def double(n: int, note: JobNote) -> int {
    note("working", "on " + str(n));
    return n * 2;
}

glob running: list[Job[int]] = [];

def:pub doubled(n: int) -> str {
    if not running {
        running.append(flow double(n));
    }
    j = running[0];
    if not j.done() {
        return "running";
    }
    running.clear();
    return str(wait j) + " " + str(j.notes());
}
```

Calling `doubled` with `{"args": {"n": 21}}` answers `"running"` until the job has finished, then
`"42 [('working', 'on 21')]"`.

- **A job's function** takes two parameters: its input, and a `JobNote`, `note(phase, text)`, which
  it calls to say how it is getting on. Any other shape does not compile (E0109).
- **`flow f(x)`** of a job starts it on its input and gives a `Job[R]` at once, `R` the function's
  result type. The input and the result cross to where the job runs and back as
  [a crossing's values do](crossings.md).
- **`j.done()`** is whether it has ended, without waiting. **`j.notes()`** gives the notes made
  since it was last called.
- **`wait j`** waits for the job and gives its result. A job that failed raises `JobFailed`, from
  `stdjac`, with what it failed with.
- A job does not see the server's graph and does not change it. It returns what the server should
  keep.
- A job of the module a program starts at cannot be started (E5090): put it in a module of its
  own.
- **A job is its own space's to start.** It is no endpoint: one tagged `:pub` or `:prot`, or
  wired to a module of another space, is E2223. What another space or a caller wants of a job, a
  function of the job's space gives them, as `doubled` does above.

What runs a job is the project's `jobs` plugin. The standard one, `process_jobs`, runs each in a
copy of the program.

## Pages of other origins

A page calls the app that serves it at its own origin, and needs nothing more
([Crossings](crossings.md#a-pages-calls-go-through-its-app)). A page served from another origin (another
host, another port: a page's own dev server, a phone app's bundle, a site elsewhere) is let read
the app's replies by its browser only where the app's `http` transport lists that origin, in
`[transport.http]`:

```toml
[transport.http]
origins = "https://notes.example.com, http://localhost:5173"
```

or `JAC_TRANSPORT_ORIGINS` where the program runs.

- **An origin is `scheme://host[:port]`,** as the browser sends it in `Origin`: no path and no
  `/` at its end, the port only where it is not the scheme's own. It is compared exactly. The
  origins are separated by commas or spaces, and `*` among them is every origin.
- **A reply to a request from a listed origin names it,** in `Access-Control-Allow-Origin`: a
  call's, a stream's and a file's alike. With the setting, every reply says `Vary: Origin`.
- **The transport answers a listed origin's preflight itself:** 204, allowing the methods a
  function's path may have (`GET, HEAD, POST, PUT, PATCH, DELETE`), the headers a page's runtime
  sends (`Authorization`, `Content-Type`) and any other the browser asks for, for two hours.
- **A page sends its session in `Authorization`, never in a cookie,** so the app allows no
  credentials, and a listed origin's page can send nothing that a program calling the app could
  not.
- **A request from an origin not listed is answered as any is,** with no header that lets its
  browser read the reply, which the browser then refuses its page. A program that calls the app
  sends no origin, and nothing here concerns it.
- With no setting, as with an empty one, the transport sends none of these headers and answers
  no preflight.

## What the server will and will not read

| Limit | Value |
|---|---|
| Calls at once | 256, each on a thread of its own; a call past that waits for one ([Calls at once](#calls-at-once)) |
| A request's head | 1 MiB (431 past it) |
| A request's body | 16 MiB (413 past it), read by its `Content-Length`; a chunked body is 411 |
| `Content-Length` that is not a number, or is negative | 400 |
| `Transfer-Encoding` other than `chunked` | 501 |
| A first line that is not HTTP | 400 |
| Open connections with a request still to come | 512; past that the one open longest is closed |
| Time to send a request | 60 seconds |
| A stream's silence | 15 seconds, then the comment `: still here` |
| A call not yet answered | Each 15 seconds, an interim reply (`HTTP/1.1 100 Continue`), which a client passes over: its caller waits as long as the call takes, and gives up only on a server that says nothing. A client that asked with HTTP/1.0 is sent none |

Each reply closes its connection. Nothing a client sends ends the server: a request it will not
read is answered with the status that says why, idle connections past the 512 it keeps are closed
while it goes on answering, and its memory does not grow with the calls it serves.

For TLS, compression and many connections at once, put the server behind a reverse proxy.

## Environment variables

| Variable | Read by | Meaning |
|---|---|---|
| `JAC_<APP>_LISTEN` | A serving app | The address to listen on, `host:port`. Default `127.0.0.1:8000`. |
| `JAC_<APP>_DATA` | A serving app | Where its standard plugins keep its graph, accounts and jobs ([An app's data](data.md)) |
| `JAC_FRESH` | A serving app | `1`: start with no data ([An app's data](data.md)) |
| `JAC_<APP>_ARRANGEMENT` | An app whose artifact holds several arrangements | The arrangement it runs as ([Building apps](building.md#several-arrangements-in-one-artifact)) |
| `JAC_TICKS_OFF` | A serving app | Scheduled functions to skip: `all`, or their names |
| `JAC_<ABSTRACTION>`, `JAC_<ABSTRACTION>_<FIELD>` | A program | Which of its plugins it runs with, and a setting of that plugin or of its abstraction ([Plugins](plugins.md)) |
| `JAC_DEPLOY_KEY` | Servers and callers | The deployment's key ([Crossings](crossings.md)) |
| `JAC_REMOTE_<SPACE>` | A caller | Where a space it does not run is |
| `JAC_REMOTE_TOKEN` | A native or cpython caller | The session it calls as |

`<APP>` and `<SPACE>` are the names uppercased, with every character that is not a letter or a
digit made `_`: the app `my-site` reads `JAC_MY_SITE_LISTEN`.
