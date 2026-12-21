---
description: What each host runs, reaches and refuses - native, bare, browser, wasm, node, cpython and hermes spaces, desktop apps in a window with their arrangements and local users, and phone apps - and the artifact each makes.
keywords: host, hosts, native space, node space, cpython space, hermes space, phone app, @jac/mobui, JAC_<SPACE>_CODE
---
# Hosts

A space's host, written after its name in the archwire (`space api: native { ... }`), says what
its code is compiled to and where it runs ([the archwire](archwire.md), `neojac docs graph spaces`).
The language is the same on every host; what a host provides around it, and what it cannot run
yet, differs. A host is one of seven words; any other is E1226.

| Host | Compiled to | Runs | Its `ui` plugin |
|---|---|---|---|
| `native` | Machine code, through LLVM | The app's own process | It has none |
| `bare` | Machine code, through LLVM, with no runtime and no C library | By itself: a static Linux executable, or a UEFI application a machine's firmware starts | It has none |
| `browser` | ES modules, bundled | A browser tab, or a desktop app's window | `react`, unless `jac.toml` names another |
| `wasm` | A WebAssembly module | Inside a page of a browser space | It has none |
| `node` | ES modules | Node: its own process, or a native app's | `none` |
| `cpython` | CPython code objects | CPython: its own process, or a native app's | It has none |
| `hermes` | Hermes bytecode | A phone app, on React Native | `react_native`, unless `jac.toml` names another |

A program means the same on every host, but for the differences listed under
[Where the language differs by host](host-differences.md).

## native

A native space is compiled as any neojac program is. It reaches C libraries, Python packages
through CPython embedded in the program, and npm packages through Node embedded in the program
(see the interop pages: `neojac docs search interop`).

An app's program is its native space's `entry`: that module's `with entry` code runs, and the
program ends when it does. Serving the app and showing it in a window are things that code does,
by calling `serve()` and `show()` ([below](#an-apps-program)). An app whose native spaces have no
`entry` has the entry its declaration implies: it serves them ([Serving a space](server.md)), or,
when it runs a browser space, shows that space in a window ([Desktop apps](desktop.md)).
Several native spaces in one app are one program, and the calls between them are ordinary calls.

### An app's program

`serve`, `stop_serving` and `show` are imported from `stdjac`. A program that never calls
`serve` or `show` is an ordinary run of a program: it opens none of the app's data, listens on no
address and writes nothing.

`archwire.jac`:

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph spaces {
    space tool: native { entry tool; svc; }
    space site: browser { entry web; pages.*; }

    app tool { run tool; serve site; }
}
```

`tool.jac`:

<!-- example: not checked: it is one module of an app's program -->
```jac
"""Where the tool starts: it prints the count of notes, serves the app, or shows its page in a window."""

import sys;
import from stdjac { serve, show }

with entry {
    asked = sys.argv[1:len(sys.argv)];
    if asked == ["serve"] {
        serve("127.0.0.1:0", lambda (at: str) { print(f"open http://{at}/", flush=True); });
    } elif asked == ["window"] {
        show();
    } else {
        print(count_notes());
    }
}
```

`tool` with no arguments prints and ends; `tool serve` serves the app's endpoints (the `:pub`
functions of `svc`) and its page, and says where; `tool window` shows the page in a window.

| Call | Does | Returns |
|---|---|---|
| `serve(at: str = "", listening: Callable[[str], None] \| None = None)` | Serves the app as an app with no `entry` serves: its spaces' endpoints, its routes, its pages, signing in, its scheduled functions ([Serving a space](server.md)). `at` is where it listens, a host and a port (`127.0.0.1:0` for a free port); with none, the app's own address, `JAC_<APP>_LISTEN`, else `127.0.0.1:8000`. Under `neojac dev`, where `neojac dev` says, whatever `at` is. In the run that serves a window, where the window's is, whatever `at` is (below) | Once `stop_serving()` is called and the calls being answered are answered; until then the program serves. `listening` is called with the address it listens at, its port chosen (`127.0.0.1:52711`), once it listens and before it answers a call; with no `listening`, the program prints `listening on http://<address>/` there |
| `stop_serving()` | Ends the serving: the app stops taking calls, and gives each call it is answering up to 10 seconds to be answered. It may be called from anywhere in the program: an endpoint, a scheduled function, another thread | At once. `RuntimeError` where nothing serves |
| `show(path: str = "", args: list[str] \| None = None)` | Shows the app's page in a window ([Desktop apps](desktop.md)), served by a second run of the program, its server, with `args` for its arguments, else the window's own. `path` is the page's path from `/`, which may carry a query and a `#fragment`; with none, the page of the browser space the app runs, else of the first it serves | When the window is closed, its server ended |

- **When it cannot.** `serve()` that cannot listen at its address, or cannot open the app's data,
  says why and ends the program with status 1, as an app with no `entry` does. `show()` where no
  window can be shown says `this app's window cannot be shown:` with the reason, and ends the
  program with status 1.
- **What the program keeps.** A program with an `entry` keeps no graph and no files, whether or
  not it serves: its graph is its run's, in memory, and each signed-in caller's `root` is a root
  of their own for as long as the program runs ([An app's data](data.md)). Signing in is the
  project's `auth` plugin's, which `serve()` opens; the standard `accounts` keeps its accounts in
  the app's data directory. An app whose graph is kept has no `entry`.
- **The server is the program again.** `show()` starts the program a second time as its window's
  server, with the arguments `show()` was given, else with the window's own. That run is an
  ordinary run of the program: its entry's code runs, and what the code does before it comes to
  `show()` it does in both processes, the window's and the server's. Where the server's run comes
  to `show()` or to `serve()`, that call serves the window: on loopback, at a port the system
  picks, whatever `serve()`'s `at` is, telling `listening` the address as it tells it anywhere.
  It ends when the window's process does, and its code after that call does not run. A server's
  run that ends without coming to either is a server that ended before it listened. The cpython
  and node spaces the app runs start in both processes.
- **What comes after serving.** When `stop_serving()` ends it, `serve()`, or a `show()` that serves
  a window, returns to its caller, and the program goes on and ends as its code says, with the
  status its code gives. In a window's server, the window ends when the server does
  ([Desktop apps](desktop.md)).
- **Once.** A program serves once and shows its window once: a second `serve()` or `show()` raises
  `RuntimeError`, after serving has ended too, as does either in a program that is no app's.
- **An app that imports `show` and has no page to show** is E2356.
- `show` is a native space's; in a cpython space it is E5090, as `serve`, `stop_serving` and
  `show` are in a node or wasm space.

## bare

A bare space is a program of its own code and nothing else: no runtime, no C library, no heap. It
has an `entry`, it is the one space its app runs, and nothing in it is called from another space.
What it may use, what its entry is given, and how it is built for Linux and for UEFI are on
[Bare programs](bare.md).

## browser

A browser space is compiled to JavaScript and bundled ([UI plugins and bundlers](ui-bindings.md)). An app
either **serves** it, handing it to browsers from its own address ([Pages](pages.md)), or
**runs** it, which makes the app a desktop app ([Desktop apps](desktop.md)).

## wasm

A wasm space is one module, and what it imports, compiled to WebAssembly for `wasm32-wasi`. It is
one of two things, by whether it has an `entry`:

| The space | Is | Its page |
|---|---|---|
| `space calc: wasm { calc; }` | A library of its `:pub` functions | A browser space of the project's, whose pages call them |
| `space web: wasm { entry main; }` | A program: its `with entry` code | A canvas, which is the program's window: in a page neojac makes, or in a page of a browser space the app serves beside it |

What a page hands its module, the files it opens, a program's loop on a canvas, and what raylib's
window is in a page are on [Wasm spaces](wasm.md) (`neojac docs wasm`).

## node

A node space is Jac compiled to JavaScript and run on Node, the one neojac ships. Its imports
resolve as Node resolves them, under Node's `node` condition, so it can use Node's built-in
modules and the project's npm packages:

`api.jac`, the module of `space svc: node { api; }` in `app svc { run svc; }`:

<!-- example: not checked: a module of a node space, with npm imports -->
```jac
"""A greeting, and the platform the server runs on."""

import from "node:path" { join }
import from "node:os" { platform }

obj Reply {
    has text: str,
        parts: list[str] = [];
}

def:pub greet(name: str) -> Reply {
    return Reply(text="hello " + name, parts=[join("a", name)]);
}

def:pub where -> str {
    return str(platform());
}
```

```sh
curl -X POST http://127.0.0.1:8000/__jac/call/svc/api/where
```

```text
{"ok":true,"data":"darwin"}
```

- **It serves** its `:pub` functions, and the untagged ones another space calls (with the
  deployment's key), at `JAC_<APP>_LISTEN`, in the same request and reply form as a native space
  ([Serving a space](server.md)).
- **Its calls of other spaces are awaited**, as in any JavaScript host, and it may call only their
  `:pub` and `:prot` functions and walkers (E1210).
- **Its artifact**, when an app runs it alone, is `dist/<app>/`: the launcher `dist/<app>/<app>`
  that starts it, and beside it `dist/<app>/@app/`, which holds its modules (`.mjs`), Node and
  the project's npm packages. No app's name starts with `@`, so no app is named as a directory of
  what it runs.
- **It keeps a graph of its own**, as a native space does: `root ++> Spot(v=1) ++> Spot(v=2);`,
  `root spawn Look()`, `visit [-->]` and a walker's `reports` work there. Only a walker as an
  endpoint is refused (below).

A node space refuses, with E5090, what Node cannot do yet:

| Refused | Message |
|---|---|
| A `:prot` function | `` `:prot` in a node space `` |
| A walker as an endpoint | `a walker endpoint in a node space` |

**JSX in a node space** is calls of the JSX runtime its `ui` plugin's `[ui.jsx]` names
([UI bindings](ui-bindings.md#a-projects-own-ui-plugin)), which the compiler writes itself: under
`react`, `<ul>{[<Item name={x} /> for x in names]}</ul>` is `jsx("ul", { children: [...] })` of
`react/jsx-runtime`, which renders on the server. A plugin with no `[ui.jsx]` table, as the
standard `none`, refuses JSX (E5178).

A node space may call another space's stream, and reads it with `async for`
([Crossings](crossings.md#calling-a-stream)).

A node space has its own small standard library, as a browser and a hermes space have: `sys`,
`copy`, `math`, and parts of `asyncio`, `io` and `struct`. What else a native program imports by
Python's names (`json`, `os`, `os.path`, `re`, `time`, `random`, `datetime`, `collections`,
`itertools`, `hashlib`, `base64`, `binascii`, ...) is defined by the native runtime, and each use
of it is E1540 (`'match' of re needs the native runtime's own definitions, which a node space
does not provide`). Use Node's modules (`node:path`, `node:os`, `node:crypto`) or npm packages
there instead, and in a page the browser's own ([JavaScript in a browser space](browser-js.md)).

| Module | Works on a JavaScript host | Refused (E1540) |
|---|---|---|
| `sys` | `sys.platform`, `sys.argv`, ... | |
| `copy` | `copy`, `deepcopy` | |
| `math`, `math.integer` | The constants and every function but those refused, with native code's results and errors ([math](../library/math.md)) | `erf`, `erfc`, `fma`, `prod`, `sumprod`; `cmath` |
| `asyncio` | `sleep`, `create_task`, `gather` (`return_exceptions=`), on the host's own event loop. A task is awaited for what its coroutine gives | `run`, a task's methods (`cancel`, `done`, `result`) and everything else: a module's code awaits directly ([Async](../language/async.md#module-code-that-awaits)) |
| `struct` | `pack`, `unpack`, `calcsize` | `unpack_from`, `pack_into`, `iter_unpack`, `Struct` |
| `io` | `StringIO`, `BytesIO`; a class deriving from `io.TextIOBase` that defines `write` | A method such a class inherits (`writelines`) |

## cpython

A cpython space is Jac lowered to Python and run on CPython, the one neojac ships. Its code is
compiled to CPython's code objects with the `.jac` file as their file, so a traceback points at
the Jac source:

```text
  File "main.jac", line 17, in <module>
    fail(0);

  File "main.jac", line 10, in fail
    return 10 // n;

ZeroDivisionError: division by zero
```

What differs from a native space:

- **Imports are CPython's.** `import os;` is CPython's `os`, a Python package from the project's
  environment is imported as Python, and a `.py` file in the space is a module of it, wired in and
  shipped as it is. For `space svc: cpython { api | helper; }` with `helper.py`,
  `helper ++> api { shout }` binds its `shout`, and `helper ++> api;` binds the module,
  read as `helper.shout`. A function in `helper.py` can import a Jac module in the same space
  when it runs. Importing `pkg.child` runs a retained `pkg/__init__.py` before `child.jac`.
  CPython reuses the package after a successful import and retries a failed initializer on
  the next import.
- **A name of Python's `builtins` is Python's.** `compile`, `exec`, `eval`, `breakpoint`, `__import__`,
  and `__builtins__`, which every Python module has, are read and called as Python reads and calls
  them, where nothing of the program declares the name. Natively and on a JavaScript host they are
  unknown names (W2001).
- **`int` is Python's**, with no limit (`2 ** 100` is exact). A sized type (`u8`, `i32`, `i64`)
  keeps its range and raises `OverflowError` past it.
- **An `obj` is a Python class** with the fields, `init`, `postinit`, properties, repr and
  equality a native one has.
- **The entry module runs as `__main__`.**
- **A module's declarations are made in file order**, as Python makes them: each `def` and class
  where its statement stands, among the module's `with entry` code. One that module code above it
  calls is made just above that code, and one a global's value or another module's code reaches
  is made with the module. So `importlib.reload` of a module runs its code again as Python does: a
  `def` below code that raises is left as it was, one above it made anew. Natively and on a
  JavaScript host every declaration is made before any of the module's code. The space's
  loader supplies a `__spec__` for modules loaded at startup and for those first loaded by
  an import. Both support `importlib.reload`.
- **A module is a value**: a name bound to a module, or a submodule named through its package, is
  Python's module object, so `getattr(m, "f")`, `vars(m)` and `mock.patch.object(m, "f", ...)`
  take the module itself, and a dunder the module does not declare (`m.__doc__`, `m.__file__`)
  is Python's read of it. Natively and on a JavaScript host a module is no value (E5090): a native
  module has no object holding its globals, and a JavaScript module's namespace is read-only.
- **A module-level def's default that reads a global bound once is Python's own default value**,
  made with the def, so `inspect.signature` shows it; every other default is made at each call,
  as on every host ([A default made once](../interop/python-classes.md#a-default-made-once)).
- **A static written through a subclass is the subclass's own attribute**, as in Python; on every
  other host it is E1640 ([Static fields](../language/fields.md#static-fields)).
- **A file cannot be imported by path** (E5090).

Walkers, nodes and edges work as they do natively. A cpython space with no `entry` serves exactly
as a native one does: its functions, streams and walkers with their callers' roots, each call on a
thread of its own, its graph kept in SQLite, accounts and `:prot`, `by`, scheduled functions
and jobs. A call it makes of another space blocks until the reply, and a stream it calls is read
with `for`, as in a native one ([Crossings](crossings.md)).

`neojac emit-py <space> -o <dir>` writes a cpython space's code objects and, in `<dir>/py/`, each
Jac module as Python source. Python files kept in the project travel with the space at their
import paths under `<dir>/`, with their source encoding and line endings intact. The compiler
follows the project's import wires through these files and includes package initializers. A
function-local import still runs only when Python reaches it.

An app that runs a cpython space alone is `dist/<app>/`: the launcher `dist/<app>/<app>`, and
beside it `dist/<app>/@app/`, which holds the code (`@app/py/`, `@app/__main__.py`), CPython
(`@app/python3.15`, with the library it is, `libneojac-python`, beside it) and its home (the standard library compressed in `@app/lib/python315.zip`,
the project's packages in `@app/lib/python3.15/site-packages`). On Windows the home is laid out as
CPython's is there: `@app/python315.zip`, and the packages in `@app/Lib/site-packages`.

## Other hosts in a native app's process

A native app may run one cpython space and one node space beside its native spaces, in its own
process. The app's program embeds CPython and Node and starts each space from its code, which the
artifact keeps beside the program in `spaces/<space>/` (`JAC_<SPACE>_CODE` names another
directory):

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph spaces {
    space api: native { front; }
    space ml: cpython { model; }
    space js: node { tools; }

    app web { run api, ml, js; }
}
```

- The calls between them are carried inside the process, each way, serialized as a request is.
- The app serves the endpoints of all three at its one address:
  `/__jac/call/ml/model/where` reaches the cpython space.
- **A stream is carried inside the process too.** A call there is answered whole, so a stream
  crosses as one its reader pulls: each item is asked for as the reader takes it, in every
  direction (the app's spaces reading the cpython or the node space's stream endpoints, and
  those reading the app's), and a reader that leaves early closes it. The app serves a carried
  space's stream endpoint as it serves its own, each item an event as it is made.
- **The node space answers one call at a time.** Node runs on the thread that started it, the
  program's first, which in a serving app is the server's loop. A call of the node space from
  another thread (an endpoint's call has a thread of its own) is made by the loop for it, and the
  calling thread waits for the answer. In a program with an `entry`, which has no loop until it
  calls `serve()`, a call of the node space from any thread but the first raises `RuntimeError`.
- The cpython space keeps its graph in a store of its own, under the app's data directory
  ([An app's data](data.md)). Its scheduled functions run on the app's loop, and its jobs in
  copies of the app's program.
- A program with an `entry` starts such spaces too, before its entry's code runs.

Two cpython spaces, or two node spaces, in one app's process are E5090.

## hermes

A hermes space is a phone app on React Native. Its `entry` module's `app` function is the app's
root component, and its components use React Native's elements:

<!-- example: not checked: an entry is a module of a hermes space, with JSX and a crossing -->
```jac
import from "react-native" { Text, View }

def:pub app -> JsxElement {
    has reply: str = "";

    async can with entry {
        reply = await ping();
    }

    return <View><Text>{reply}</Text></View>;
}
```

- `@jac/mobui` re-exports React Native's common elements (`View`, `Text`, `Pressable`,
  `ScrollView`, `TextInput`, `Image`, `FlatList`, `StyleSheet`, ...) from `react-native`. A space
  that imports it needs `react-native` among its npm packages, whatever its host and its `ui`
  plugin, and whether the runtime's `mobui` is JavaScript or ported to Jac: the import is E1650
  otherwise. A module no space holds can import them and be shared with a browser space that has
  `react-native` among its packages and whose Vite configuration aliases it to `react-native-web`
  (`resolve: { alias: [{ find: /^react-native$/, replacement: "react-native-web" }] }`).
- Lowercase tags are E1221, and text directly in a `View` is E1220.
- Its globals are React Native's, typed from React Native's own declarations in the space's npm
  tree, whether or not a module imports `react-native`: the timers (`setTimeout`, `setInterval`
  and their `clear`s), `requestAnimationFrame`, `fetch`, `console`, `XMLHttpRequest`,
  `WebSocket`, `URL`, beside the language's own (`JSON`, `Promise`, `Date`, `Math`,
  `globalThis`). A browser's names are not among them: `document` and `window` are W2001.
- **It keeps no graph.** It may make a node and read its `jid` (a node that crossed from another
  space carries its own), but `root`, a connect, a `spawn`, an edge reference and a walker's
  `report` or `visit` are each E1540 (`a connect needs a graph, which a hermes space does not
  provide`). The graph is the spaces' it calls.
- Its `sys.platform` is the device's, as Python names it: `android` or `ios`. It is `web` where
  the app is shown as a page, which Expo's dev server does for a browser
  ([UI plugins and bundlers](ui-bindings.md#expo)).
- The app calls each space it reaches directly, at the URL `[apps.<app>.remote]` gives it, baked
  into the bundle. A signed-in session's token lasts as long as the app's process.
- A stream it calls is read with `async for`, as in a browser. React Native's `fetch` gives no
  body to read as it arrives, so the stream is read from an `XMLHttpRequest`'s progress.
- Its bundler is Expo, and its artifact is `dist/<app>/`: the app's bundles for Android and iOS,
  and `<app>.apk`, the app an Android phone installs, where the Android SDK is at hand.
  `neojac run <app>` puts it on a connected phone or an emulator and starts it
  ([UI plugins and bundlers](ui-bindings.md#expo)).

## Desktop apps

An app that **runs** a browser space is a desktop app: the space in a window of its own, the
platform's web view, served by a second run of the program
([An app's program](#an-apps-program)). Its window's settings, how it ends, menus and several
windows, one program that works with a server or alone, and local users are on
[Desktop apps](desktop.md) (`neojac docs desktop app`).

## Where the language differs by host

A program means the same on every host, but for a short list of differences by design: CPython's
`int` and printing in a cpython space, JavaScript's numbers and strings in a node, browser or
hermes space, and a few more. They are on
[Where the language differs by host](host-differences.md) (`neojac docs apps/host-differences`).

## What is rejected

| Code | Cause |
|---|---|
| E1226 | A host that is not one of the six |
| E1540 | In a cpython, node, browser or hermes space: a use of C, a C function, record or global ([C libraries](../interop/c-libraries.md)). In a node, browser or hermes space: a standard-library module or function only the native runtime defines (`'erf' of math`, `'run' of asyncio`). In a hermes space: anything that needs a graph. In a browser, hermes or node space: a stdjac name, built in or imported, whose module needs the native runtime (`stdjac.remote`, `stdjac.graph`, `stdjac.plan`, and the modules of the server's words: `stdjac.auth`, `stdjac.jobs`, `stdjac.limits`, `stdjac.routes`, `stdjac.schedule`, `stdjac.static_files`) |
| E1210 | A browser, hermes or node space calls an untagged function or walker of another space |
| E1220, E1221 | Text or a lowercase tag React Native does not show |
| E5178 | JSX in a space whose `ui` plugin has no `[ui.jsx]` table |
| E2356 | An app whose program imports `show` and that serves no page to show |
| E5090 | In a node space: `:prot`, a walker endpoint. In a cpython space: `show`. In a node or wasm space: `serve` and `show`. In a cpython space: an import by path. In a node or wasm space: `File` and `@accepts` ([Files](files.md#by-host)). In an app: a wasm space in `run` beside native spaces, a wasm space naming no module, two cpython or two node spaces in one process, an app that neither runs nor serves a space, an app whose `profiles` hold no arrangement that runs every space the others run |
