---
description: Desktop apps - an app that runs a browser space in a window of its own, its program and its server, how it ends, its window's settings and the platforms' reasons it cannot be shown, menus and several windows with webwindow, one program with a server or without (arrangements), and local users.
keywords: desktop app, apps.window, local users, local user, local_users
---
# Desktop apps

An app that **runs** a browser space is a desktop app: the space in a window of its own.

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph spaces {
    space api: native { svc; }
    space site: browser { entry web; pages.*; }
    space calc: wasm { calc; }

    app web { run api; serve site, calc; }
    app desk { run site, calc; }
}
```

```toml
[apps.desk.remote]
api = "https://api.example.com"

[apps.desk.window]
title = "Hello"
width = 900
height = 600
```

- Its program is `show()` ([An app's program](hosts.md#an-apps-program)). The process that was started
  is the window: the one the Dock and the taskbar hold. Before it shows the window it starts the
  program again as its server, with the same arguments, which serves the space's bundle on a
  loopback port only the two know. The pages' calls go through that port to the spaces the app reaches, as a served app
  forwards them ([Crossings](crossings.md)). An app that runs no native space signs its user in
  with the first space it reaches.
- The app ends when its window closes, with status 0, and its server with it. The server ends
  whenever the window's process does, however it ended, killed included.
- When the server ends first, the window's process ends too, with status 0 if the server's was 0
  and 1 otherwise, and says `<app>: its server was stopped by signal <n>` for a server a signal
  stopped, and `<app>: its server ended with status <n>` for any other status but 1, with which
  the server has said why itself.
- Where the window cannot be shown, the app says why and ends with status 1.
- Its build is what its platform installs: a Debian package, a setup program or a disk image in
  `dist/`, of its program with its pages inside it ([Installing a desktop app](installing.md)).
  `neojac run` and `neojac dev` run the program itself.

`[apps.<app>.window]`:

| Key | Default |
|---|---|
| `title` | The app's name. The window has it until its page has a title of its own (`<title>`, `document.title`), and the page's from then on |
| `width`, `height` | 1280, 860 |
| `min_width`, `min_height` | 640, 480 |

The window is the platform's own web view, shown with the
[`webwindow`](../library/webwindow.md) module: WKWebView on macOS, WebKitGTK 4.1 on Linux, WebView2 on Windows. It
has that module's standard menus (Edit, View and Window), in the menu bar on macOS, where the app
also has its icon in the Dock and quitting it closes the window, and in a bar of its own on Linux
and Windows. It opens where it was and as large as it was when the app was last closed
([webwindow](../library/webwindow.md#where-a-window-was)). Where the window cannot be shown the app says
`this app's window cannot be shown:` with the reason, and ends with status 1:

| Platform | Reasons |
|---|---|
| macOS | `there is no desktop session to show a window in` |
| Linux | `GTK 3 and WebKitGTK 4.1 are not installed`, `there is no display to show a window on` |
| Windows | `the WebView2 runtime is not installed`, `there is no desktop to show a window on` |

**Menus of its own, a second window, or files dropped on a window** take a program that uses
[`webwindow`](../library/webwindow.md) itself: an app with an `entry` whose code calls `serve()` on
another thread, opens a `webwindow.Window` at the address `listening` is given for each window,
and calls `webwindow.run()` on its main thread
([The loop](../library/webwindow.md#the-loop-and-the-programs-other-threads)). A program with an
`entry` keeps no graph ([An app's program](hosts.md#an-apps-program)), so such an app keeps its data itself:
in files, or a SQLite database ([sqlite3](../library/sqlite3.md)), in a directory of its own.

## One program, with a server or without

A desktop app may work two ways from one program: against a server, or alone on its machine, with
the server's spaces in its own process. Each way is an **arrangement** of the app, a profile of
the archwire, and `profiles` in `jac.toml` puts them in one artifact
([Building apps](building.md#several-arrangements-in-one-artifact)):

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph spaces {
    space api: native { svc; }
    space site: browser { entry web; pages.*; }

    app web { run api; serve site; }
    app desk { run site; }
}

graph spaces local {
    app desk { run site, api; }
}
```

```toml
[apps.desk]
profiles = ["default", "local"]

[apps.desk.remote]
api = "https://api.example.com"

[auth]
local_users = true
```

- `neojac build desk` makes one program that is either. It starts as `default`, the first
  listed: the pages' calls of `api` are forwarded to `https://api.example.com`. As `local` it
  runs `api` itself, and keeps its graph and accounts in the app's data directory
  ([An app's data](data.md)).
- A page asks which arrangement it is in with `jacArrangement()`, and chooses one with
  `jacUseArrangement(name)`, from `"@jac/runtime"` ([Pages](pages.md#the-apps-arrangement)).
- When one is chosen, the window closes and the program starts again in its own place as that
  arrangement: with the same process id on Linux and macOS, and on Windows, which has no such
  call, as a new process. The choice is kept in the data directory, so the app starts as it the
  next time too. The page is signed in to no one after the change.

## Local users

`local_users = true` in `[auth]`, a setting of the `auth` abstraction that its plugins honour,
makes the people at the machine the app's users, with no password between them and it. It applies
where the window's program runs spaces of its own: in the example above, in the arrangement
`local`. As `default`, the app has no local users, and its user signs in to the server's accounts
([Signing in](signing-in.md)).

- **A local user is a name.** `sign_in()` asks who is there, offering the names it knows, and
  signs the page in as them. The first time, it makes the account `local:<name>`, which no
  password signs in to.
- **Each has a root of their own**, as every account does: `root` in a `:prot` endpoint is the
  current user's.
- **The current user is kept** in the data directory (the file `local-user`), so the app opens
  as them the next time: `sign_in()` then signs the page in at once. `sign_out()` makes the
  current user no one.
- **A name** is 1 to 256 characters, with the spaces around it dropped.
