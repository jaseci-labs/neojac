---
description: Wasm spaces - a library of functions a page calls in the browser, or a program with an entry run on a canvas; what a wasm space takes from its page (its host, WASI, files, async functions, the module that pauses itself), a program in a page neojac makes or in a page of the project's own, and what raylib's window is in a page.
keywords: wasm, wasm space, @jac/wasm_host, bind_na_host, canvas_host, run_program, program_files, pausing.wasm
---
# Wasm spaces

A wasm space (`space calc: wasm { calc; }` in the archwire, [Hosts](hosts.md)) is one module, the first its patterns name, and what it imports, compiled to
WebAssembly for `wasm32-wasi`. It is one of two things, by whether it has an `entry`:

| The space | Is | Its page |
|---|---|---|
| `space calc: wasm { calc; }` | A library of its `:pub` functions | A browser space of the project's, whose pages call them |
| `space web: wasm { entry main; }` | A program: its `with entry` code | A canvas, which is the program's window: in a page neojac makes, or in a page of a browser space the app serves beside it ([below](#a-program-in-a-page)) |

A page loads a library and calls its functions as it calls any other space's, with `await`:

`archwire.jac`:

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph spaces {
    space api: native { svc; }
    space site: browser { entry web; pages.*; }
    space calc: wasm { calc; }

    app web { run api; serve site, calc; }
}

graph import {
    calc ++> pages.sum { add }
}
```

`calc.jac`:

```jac
"""The arithmetic the page calls, run in the browser as WebAssembly."""

def:pub add(a: int, b: int) -> int {
    return a + b;
}
```

`pages/sum.jac`:

<!-- example: not checked: a page is a module of a browser space, with JSX and a crossing -->
```jac
"""The page of a sum: the two numbers its URL gives, and their total."""

def:pub page(a: str, b: str) -> JsxPage {
    has total: int = 0;

    async can with entry {
        total = await add(int(a), int(b));
    }

    return <p>{a} + {b} = {total}</p>;
}
```

`/sum/2/3` shows `2 + 3 = 5`. The call runs in the browser: nothing goes to the server.

- The app lists the wasm space under `serve`, beside the browser space whose pages call it. Its
  module is in the bundle as `static/<space>.wasm`, which the page loads from under its own
  space's `base` (`/game/static/<space>.wasm` for a page at `/game/`). A space whose module
  calls anything of its host has a second module beside it, `static/<space>.pausing.wasm`, for
  a browser that cannot suspend one
  ([below](#what-a-wasm-space-takes-from-its-page)).
- An app may serve and run nothing: it is then neojac's server alone, serving its pages.
- A wasm space cannot be in `run` beside native spaces (E5090). A desktop app may run one beside
  its browser space.
- A wasm space whose patterns name no module is E5090.
- What the `wasm32-wasi` target cannot build is refused as it is for any program built with
  `--target wasm32-wasi` (see `neojac docs build`).

## What a wasm space takes from its page

A WebAssembly module reaches nothing but what the page that loads it hands it. A wasm space's
module asks for two kinds of thing, and the page answers both from one object, the space's
**host**:

<!-- example: not checked: a page is a module of a browser space, and a host is the page's own object -->
```jac
import from "@jac/wasm_host" { bind_na_host }

with entry {
    bind_na_host(add, host);
}
```

`bind_na_host(<a function of the space>, host)` names the space by one of its functions. The page
binds the host before its first call of the space, which is when the module is loaded. Once it is,
`host.exports` is the module's exports and `host.mem` its memory.

- **Functions of a C library that is not WASI's.** An import block of any library but `c`, `m`
  and a [library the project provides](../interop/c-libraries-linking.md#a-library-the-project-provides)
  declares functions the module imports: `import from scene { def draw(x: f64, y: f64); }` is
  `host.draw`, called with numbers and answering one. A function the host has none of throws
  when it is called (`the wasm space's host has no draw`), not when the module loads.
- **WASI.** The module's C library is wasi-libc, and the page is its system:

  | The module | Is, in the page |
  |---|---|
  | Its standard output and error | The console, a line at a time |
  | Its clocks, `random` and `sched_yield` | The page's |
  | Its files | `host.files`, each file's path with its bytes. A page written in Jac gives a dict of `bytes`; the host holds it as a `Map` of `Uint8Array`s from when it is bound. Paths are from `/`, written without it: `/assets/pak0.pak` is `assets/pak0.pak` |
  | Its directories | Every directory a file's path passes through, and each path in `host.dirs`, a `Set`, for one that holds nothing yet |
  | `os.environ` | `host.env`, an object of strings |

  A file the module writes, renames or removes is written, renamed or removed in `host.files`,
  where the page reads it; nothing is kept when the page goes. With no host, or a host with no
  `files`, the module has an empty `/`. A call WASI has and a page has no answer for (a socket, a
  link) fails as WASI says an unimplemented one does (`ENOSYS`), which the standard library raises
  as `OSError`.
- **A library the project provides is not the host's, and neither is a C module.** A
  [library the project provides](../interop/c-libraries-linking.md#a-library-the-project-provides)
  is an archive built with [`neojac cc -target wasm32-wasi`](../interop/c-and-cpp.md), and a
  [C module](../interop/c-modules.md) is compiled with the program; both are linked into the
  module. What they leave undefined, the host gives by name, as it gives an import block's
  functions.
- **An `async` function of the host answers later.** The module is suspended in the call until
  the function's promise settles, and the page goes on meanwhile: its events run, its frames are
  drawn. So a module can wait for its page, for the next frame, a time, a file still on its way:

  <!-- example: not checked: a host is the page's own object, in JavaScript -->
  ```js
  export const host = {
      next_frame: async () => { await new Promise((next) => requestAnimationFrame(next)); },
  };
  ```

  **Where the browser can suspend a module, it does**: WebAssembly's JavaScript Promise
  Integration, which Chrome and Edge have. **Where it cannot, the module pauses itself.**
  Safari has no Promise Integration, and neither has the web view a desktop app's window is on
  macOS and Linux, [`neojac code --window`](../toolchain/code.md#in-a-window-of-its-own) and
  the app Neojac among them. There the page loads the space's other module,
  `static/<space>.pausing.wasm`, which an app's build writes beside the first: the same module,
  rewritten so that at a call of its host it can unwind its own stack into its memory and
  return to the page, and rewind to that call when the answer has come. Nothing is asked of the
  program, and it is the same program in both. What differs in the module that pauses itself:

  | What | In the module that pauses itself |
  |---|---|
  | Its size | Larger: about a seventh for a small raylib program |
  | Its speed | The code on the way to a call of the host checks after each call whether the module is unwinding, so it is somewhat slower; code that calls nothing of the host is as it was |
  | A tail call (`return tail`) | A call and a return: each uses a frame of the stack, so recursion that leans on tail calls to go on without end runs out of stack there |
  | How deep it may be when it waits | Its unwound stack is kept in a mebibyte of its memory. A module more deeply in its calls than that stops, saying `the wasm space was too deep in its calls to pause for its host` |

  In either, while a module waits the page may call its functions, and such a call must not
  itself wait: where the module pauses itself the second call stops, saying
  `one call of a space waits at a time`.

  A space whose module calls nothing of its host has nothing to wait for and one module, which
  every browser loads. A module built by a neojac from before the second one was built says so
  in a browser that cannot suspend it (`nor was the space built to pause itself: build its app
  again with this neojac`).

## A program in a page

A wasm space with an `entry` is a program. An app that serves it has a page for it, which
neojac makes: one canvas, and the program's `with entry` code run on it. With
[raylib](../library/raylib.md) (`neojac docs raylib`) one module is a desktop program and that
page:

`archwire.jac`:

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph spaces {
    space desktop: native { entry main; }
    space web: wasm { entry main; }

    app game { run desktop; }
    app page { serve web; }
}
```

`main.jac`:

<!-- example: not checked: it opens a window -->
```jac
"""The game's loop: a line of text drawn each frame until the window is closed."""

import from raylib {
    BeginDrawing,
    ClearBackground,
    CloseWindow,
    DrawText,
    EndDrawing,
    InitWindow,
    RAYWHITE,
    DARKGRAY,
    WindowShouldClose,
}

with entry {
    InitWindow(800, 450, "hello");
    while not WindowShouldClose() {
        BeginDrawing();
        ClearBackground(RAYWHITE);
        DrawText("the same loop, in a window and in a page", 190, 200, 20, DARKGRAY);
        EndDrawing();
    }
    CloseWindow();
}
```

```sh
neojac run game       # a window
neojac dev page       # a page, rebuilt as the source changes
```

- **The loop is the one a desktop program writes.** `EndDrawing` waits for the page's next
  frame, and `WaitTime` for its time, each as an async function of the host: the program never
  hands its loop to the page as a callback. It does so in every browser: where one cannot
  suspend a module, Safari for one, the page loads the module built to
  [pause itself](#what-a-wasm-space-takes-from-its-page).
- **The page is at the space's `base`** (`/` unless `[spaces.<name>] base` says another), with
  the title `[spaces.<name>.document]` gives it until the program names its window. `neojac
  code` shows it in the app's card as it shows any page.
- **The page's keyboard is the program's.** The canvas has the focus whenever the page has it:
  when the program opens its window, after a click beside the canvas, and when the page is
  given the focus again, as a frame is by the page that holds it (`neojac code`'s app card,
  made wide or narrow). No click on the canvas is needed for the program to hear a key.
- **When the entry code ends, the page says so** (`The program ended.`), and a program that
  stops on an error says the error.
- **The page's files are the module's own `/`, which starts with what `jac.toml` lists for the
  space.** A program that opens a file of the project (`LoadTexture("assets/hero.png")`,
  `open("levels/one.txt")`) finds it beside the desktop program, and in the page where the
  project says the space carries it:

  ```toml
  [spaces.web]
  files = ["assets", "levels/one.txt"]
  ```

  Each is a file or a directory of the project, a path from its top, and a directory is carried
  whole. The build puts them beside the page (`static/<space>.files/`, under the space's `base`),
  and the page fetches every one before the program's entry runs, saying how many it has, so the
  program opens them by the paths it uses on a desktop. A file that is not listed is not there. A path that names
  nothing, or leads out of the project, and a list for a space that is neither a wasm space with
  an entry nor a browser space, whose page serves its files at the same place
  ([Pages](pages.md#files-a-page-serves)), are E5158. A page of the project's own takes them with `program_files`, and may add
  its own (below).

**A page of the project's own** hosts the program where it has more to show than a canvas, or
more to give the program than the project's files. The program is written as it is for any
page, `space web: wasm { entry main; }`. An app that serves a browser space beside it makes no
page for the program: the browser space's page gives it a canvas and starts it.

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph spaces {
    space desktop: native { entry main; }
    space web: wasm { entry main; }
    space front: browser { entry front; }

    app game { run desktop; }
    app site { serve front, web; }
}
```

`front.jac`:

<!-- example: not checked: a module of a browser space, in an app that serves a wasm space -->
```jac
"""The game's page: the canvas the program runs on, and what it says when the program ends."""

import from "@jac/runtime" { mount }
import from "@jac/wasm_host" { canvas_host, program_files, run_program }

async def start {
    files = await program_files("web");
    files["saves/last.txt"] = b"level 3";
    host = canvas_host(
        document.getElementById("game"), {"files": files, "env": {"PLAYER": "pip"}}
    );
    await run_program("web", host);
    document.getElementById("said").textContent = "Thanks for playing.";
}

def Page -> JsxElement {
    return <main><canvas id="game" /><p id="said" /></main>;
}

with entry {
    mount(lambda -> any { return <Page />; }, document.getElementById("root"));
    await start();
}
```

- **`run_program(space, host)` runs the space's entry code on the host**, once for a page. It
  settles when that code has ended, and is refused with what stopped it when it did not end by
  itself. The space is named as the archwire names it.
- **`program_files(space)` fetches the files `jac.toml` lists for the space**, each path with
  its bytes, as the page neojac makes does. The page adds what the project does not hold: a
  file its user chose, or one a native space of the app serves.
- **The same `main` is the desktop program.** A module of its own that holds the loop for the
  page is not needed, and a function of a library space that loops still works as any function
  does.

`canvas_host(canvas, options)` is a host as above, with these options:

| Option | Is |
|---|---|
| `files` | The module's files: each path with its bytes, a dict in Jac |
| `env` | Its environment, an object of strings |
| `sized(width, height)` | Told the size of a window that is not the page's to lay out, when the program opens it and when it changes it |
| `titled(title)` | Told the window's title |

`host.close()` stops telling the module what its user does, once its program has ended.

**What raylib's window is in a page:**

| In the program | In the page |
|---|---|
| `InitWindow(width, height, title)` | The canvas, `width` by `height` pixels. The page neojac makes scales it to fit, keeping its shape |
| `FLAG_WINDOW_RESIZABLE` | The canvas is as large as the page lays it out, and `IsWindowResized` says when that changes |
| `FLAG_WINDOW_HIGHDPI` | The canvas is drawn at the display's pixels, as many to each of the page's as the browser's device pixel ratio, and shown at the window's size. The window's size (`GetScreenWidth`), the pointer and the touches are in the page's pixels, `GetRenderWidth` is the canvas's, and `GetWindowScaleDPI` is the ratio, which follows the page as it is zoomed or moved to another screen: `IsWindowResized` says when it changes. A page in fullscreen keeps it, where a desktop's fullscreen drops it. Without the flag the canvas is the window's pixels, and `GetWindowScaleDPI` is 1 |
| `SetWindowSize` | Resizes a canvas that is not resizable |
| Keys, the pointer, its buttons and the wheel | The canvas's, while it has the focus: a click gives it |
| Touches: `GetTouchPointCount`, `GetTouchPosition`, `GetTouchPointId`, and the gestures | The canvas's, and the page neither scrolls nor zooms under them. The first touch is also the pointer, with its left button down, as on raylib's Android, and the pointer is a touch to the gestures, as on a desktop |
| `SetMouseCursor`, `HideCursor`, `ShowCursor` | The canvas's pointer, each of raylib's shapes as its CSS cursor |
| `DisableCursor` | The pointer is hidden, captured at the user's next click, and let go by Escape |
| `ToggleFullscreen` | The canvas fills the screen, where the browser allows it: soon after a key or a click |
| `SetTargetFPS` | The program waits out the rest of each frame's time. With none, a frame is the display's |
| Sound | The page's audio output, which a browser starts at the user's first key or click |
| Files | The host's `files`, in the page's memory: what the program writes is there until the page is loaded again, and is kept nowhere else |
| `SetClipboardText`, `GetClipboardText` | The browser's clipboard, which the program waits for. A browser writes it for a page that has the focus, and reads it for one whose user allows it, asking them first where they have not said; the program waits for their answer. Where the browser refuses, the log says why, and `GetClipboardText` answers `NULL` (`None`), as a window that finds no text does |
| `OpenURL` | A tab or window of its own, where the browser allows it: soon after a key or a click. A URL with a `'` in it, as on a desktop, and one that is a script (`javascript:`) are not opened; the log says so, and says where the browser opened nothing |
| `IsFileDropped`, `LoadDroppedFiles` | Files and folders dropped on the canvas, put in the host's `files` under `/dropped/<n>/`, a directory for each drop, where the program reads them at the paths it is given |
| `GetKeyName` | The name the browser's map of the keyboard's layout gives the key (`navigator.keyboard`: Chrome and Edge have one), read as the window opens and when the page is given the focus again. In a browser that has none, Firefox and Safari, `""` |
| Gamepads | The browser's, up to four: `IsGamepadAvailable`, the buttons, the sticks and the triggers answer for each, by raylib's own names where the browser knows the gamepad's layout (its `standard` mapping), and by the gamepad's own numbering where it does not. `GetGamepadName` is the name the browser gives. `SetGamepadVibration` shakes one that can be shaken |
| Monitors, the window's place, icon and opacity | Not there: each answers as a window with none does |

A browser shows a page a gamepad only once its user has pressed a button of it, so
`IsGamepadAvailable` is false until then. A page shown in a frame of another site has the
gamepads, the clipboard and the map of the keyboard's layout where the frame allows them
(`allow="clipboard-read; clipboard-write; keyboard-map; gamepad"`), as the App card of
[`neojac code`](../toolchain/code.md) does.
