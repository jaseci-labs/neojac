---
description: neojac code, a project worked on in a browser, or in a window of its own and as the app Neojac on macOS, Linux and Windows - its architecture as a picture that follows the project as it is edited, a module's code read by the language server, sessions of work with coding agents, the project's history, its repository with the pull requests, issues and workflow runs its host holds, its apps run where they can be seen, and neojac's documentation beside them, dark or light; a directory with no archwire.jac, opened as it is; the page served by another program, for someone else's browser, to one who drives and any number who watch; and a project recorded as files a page reads with no server.
keywords: code, JacGame Studio, Perihelion, FrameGraph, Playtest, Greywake, workbench, viewer, desktop, neojac desktop, open projects, close a project, switch project, sidebar, welcome, --welcome, first start, no project, clone a repository, open a folder, install progress, adding an agent, docs reader, dark theme, light theme, neojac_theme, --window, Neojac.app, app.log, NEOJAC_CODE_FOR, WSL, Windows Subsystem for Linux, WSL project, Open in WSL, wsl.localhost, NEOJAC_WSL_NEOJAC, coding agent, agent session, history slider, running app, empty project, blank project, new project, make this a repository, git init, Repo view, repository view, changes, branches, pull request, review, issues, Actions, workflow run, GitHub, sign in to GitHub, device code, oauthClientId, single sign-on, SSO, publish to GitHub, hosted, token, secret, origin, CORS, watcher, driver, gateway, recording, where.json
---
# code

`neojac code` opens a project in a browser, to be worked on there: its architecture as
[`neojac arch`](arch.md) draws it, the code of what is opened, sessions of work with coding
agents, the project's history, [its repository](#the-repository) and what its host holds of it,
its apps as they run, and neojac's [documentation](#the-docs).

```sh
neojac code                          # open the project, or a directory that is to become one
neojac code platform                 # open it on one layer
neojac code --window                 # show it in a window of the app Neojac
neojac code --listen 9090            # serve it at another port
neojac code --record shop-recording  # write what the page shows as files
```

It serves a page and prints where:

```text
shop is open at http://127.0.0.1:8090/?key=5f0c2a9e41b7d3c86a1e0f9b2d4c7a35
```

The address carries the page's key, made anew each time `neojac code` starts. The page sends it
with everything it asks, and the server answers nothing a page asks without it: the page can start
an agent and run an app, so only a browser that was given its address may ask it to. The page's own
files, which say nothing of the project, are sent to whoever asks.

It serves until it is interrupted. It opens no browser: open the address in one, or have
[`neojac browse`](browse.md) do it. With `--window` the app Neojac shows the page, in
[a window of its own](#in-a-window-of-its-own): a release of neojac is
[an app](#neojac-as-an-app) too, on macOS, Linux and Windows.

## What it opens

`neojac code` is run from anywhere inside a project, or in a directory that is not one yet.

| Where it is run | What is opened |
|---|---|
| At or under a directory with an `archwire.jac` | That project, from the directory that holds the `archwire.jac` |
| Under a `jac.toml` with no `archwire.jac` | The directory that holds the `jac.toml`, with nothing drawn |
| Anywhere else | The directory it is run in, with nothing drawn |
| [Hosted](#hosted-for-someone-elses-browser), with `--secret` | The directory it is run in, and never one above it: its host says where the workspace is. With no `archwire.jac` there, nothing is drawn |

**A directory with no `archwire.jac` is opened as it is.** Nothing is written: no `jac.toml`, no
`archwire.jac`, no module. The page says there is no architecture yet, and everything else of it
works: a session with an agent, the code of a file an agent names, the history of a git
repository. `neojac code` prints so as it starts:

```text
shelf is open at http://127.0.0.1:8090/?key=5f0c2a9e41b7d3c86a1e0f9b2d4c7a35
It has no archwire.jac yet: its architecture is drawn once one is written.
```

The picture is drawn as soon as there is an `archwire.jac`, written by hand
([Projects](projects.md)) or by an agent asked for the project. An agent in such a directory is
told that it has no `archwire.jac`, and how a project is started. A repository in another
language is taken into a project by [`neojac absorb`](packages.md#taking-in-a-repository-neojac-absorb).

**A project whose wiring has errors is opened too,** with each error drawn where it is, where
[`neojac arch`](arch.md#the-whole-project-is-checked) refuses it.

**The sessions pane lists open projects in the order they were opened.** When several
projects are open, each expanded session list scrolls independently. In the desktop app,
switching projects keeps your rows expanded or folded in that window.

- **A project is open from when it is opened,** from a page or in
  [the app](#neojac-as-an-app), with the one the page showed then, **until it is closed** from
  its row. Which are open is kept, so the next `neojac code` and the next start of the app list
  them too.
- **A click on a row shows that project.** The arrow at its left unfolds the sessions it kept,
  and a click on one of them shows the project on that conversation, opening the session again
  if it was put away. A project some `neojac code` is serving is gone to at once. For one that
  none serves, this `neojac code` starts another there, as you would by running it in that
  directory, and the page goes to it when it is up. What it started ends with it, however it
  ends.
- **Other projects show their activity** with labels like `2 working` while their agents
  have turns running or `needs you` when one waits for your answer.
  Unfolded, a session that is working or waiting is marked so. The page asks every four
  seconds while it is visible, and its server asks each other open project's own `neojac code`.
- **Projects with the same name** show enough of each folder path to distinguish them.
  Hover over a label to see the full path.
- **A row's button closes its project,** shown when the pointer is on the row. The project
  leaves the list, and what it kept, its sessions and its files, stays with it. Where its agents
  are at work or its app is running, the button asks first and closes at a second click.
  Closing ends the `neojac code` that was started for the project, by a page or by the app, and
  with it those agents and that app. One you started in a terminal goes on serving. The project
  the page shows is closed from another project's page.
- **Projects, at the head of the pane, opens the others:** the projects `neojac code` has opened
  on this machine that are not open, the newest first, each with where it is and the sessions it
  last kept. A click on one opens it, and a click on one of its sessions opens it on that
  conversation.
- **A directory is opened by its full path,** typed at the foot of that list: a project, or a
  directory that is none yet.
- **New project makes one,** as [`neojac create`](projects.md#making-a-project-neojac-create)
  does: you give its name and the directory it is made in, which starts as the one that holds
  this project. It is a directory of that name with one module that runs, a git repository with
  its first commit, and the page goes to it. What `neojac create` refuses is refused here in
  the same words, with nothing made: a name its app could not be run by, a directory that is a
  project already or that holds source.
- **Where git has no name and email for you on the machine, New project asks for them,** as
  the command does on a terminal. They are kept in git's settings for your account, and asked
  for once. Nothing is made until both are answered.
- **The list is neojac's own,** `projects.json` in its configuration directory: each project
  with when it was opened last and, where it is open, since when. Beside it is the address of
  each `neojac code` that is running (`code/`), which only you can read: an address carries its
  page's key. A hosted workspace is one project, and lists none, and makes none.

**A project in no git repository is said so,** at the foot of the pane of sessions: a session's
checkpoints, and Undo with them, are kept in the project's repository
([W2083](../reference/diagnostics/w00-w20.md#w2083)). **Make this a repository** there runs
`neojac git init` in the project and adds what a build writes (`.jac/`, `dist/`) to its
`.gitignore`. It makes no commit: what the first commit holds is yours to say. Opening a
directory still writes nothing; this is written when you ask for it.

## The welcome: no project

`neojac code --welcome` opens no project. Its page is the welcome: where a project is made,
opened or cloned, with the projects opened before, the agents and the documentation. It is what
[the app](#neojac-as-an-app) shows when it has no project to open.

```sh
neojac code --welcome                # the welcome, in a browser
neojac code --welcome --window       # in a window of the app's
```

- **It reads no directory and writes nothing where it is run.** It is served from a directory of
  neojac's own, `welcome/` in its configuration directory, which is where an agent it checks is
  started. It prints `The welcome is open at <address>`.
- **Recent lists the projects opened before,** the newest first, each with where it is and the
  sessions it last kept. A click on a project opens it, and a click on a session opens it on that
  conversation, as [the page's list of projects](#what-it-opens) does.
- **New project makes one,** by the same dialog, which starts in the directory that holds the
  project opened last, or in your home directory where there is none.
- **A directory a field asks for is chosen with the desktop's own chooser** in a window of the
  app's: **Browse...** beside the field, in the dialog that makes a project and beside the
  directory a repository is cloned into. The chooser opens in the directory the field names, or
  the nearest above it that exists, and what is chosen is written in the field. In a browser
  there is no chooser, and the directory is typed.
- **A folder is opened** by the desktop's own chooser in a window of the app's (**Open a
  folder**), and by its full path in a browser. A folder that is no project yet is opened as one
  that is to become one.
- **Clone a repository takes its address and the directory it is cloned into.** It is cloned by
  the git inside neojac, as `neojac git clone <address>` run in that directory does, under the
  name git gives it, and what was cloned is opened. While it is cloned the welcome says how far
  it is, as git does (`Receiving objects: 45% (450/1000)`). What git refuses is said in git's
  words, and nothing is asked for on a terminal: a repository that needs a password is one git
  cannot read here.
- **Agents lists installed agents and their sign-in status.** The agent in use is checked when
  the welcome opens. **Agents...** opens the same sheet a project's page has
  ([Working with an agent](#working-with-an-agent)): it adds an agent, Claude, Codex and
  Antigravity first and the registry's others below, signs one in, and sets its variables, with
  no project open.
- **Documentation opens [the docs](#the-docs)** over the welcome, which is there again when the
  reader is closed.
- **On Windows it offers the projects in each WSL distribution,** in a window of the app's:
  **Projects in Ubuntu (WSL)...** shows that distribution's own welcome
  ([Projects in WSL](#projects-in-wsl)).
- **It answers nothing of a project.** The picture, the code, the sessions, the language server
  and the App card are a project's, and the welcome's server refuses each in one sentence: `No
  project is open here: the welcome lists the projects, makes and opens them, reads the
  documentation and answers for the agents.` Of the [turns protocol](turns.md) it answers
  `initialize`, whose `project` is `null`, and the `agents/` methods.
- **`--welcome` goes with `--listen` and `--window` alone.** With a layer or a module, a view, a
  revision, `--diff`, `--record`, `--page`, `--secret` or `--address` it is refused: `--welcome
  opens no project: it goes with --listen and --window alone`.

A project opened from the welcome takes the welcome's place: in the tab of a browser, and in
the window of the app's.

## In a window of its own

`neojac code --window` asks the app Neojac to show the project in a window of the desktop's own
web view ([`webwindow`](../library/webwindow.md)) in place of a browser, and ends. The window is
the app's: it stays when the terminal is closed.

```sh
neojac code --window                 # the project, in a window
neojac code --window core.clock      # on one module
neojac code --window --diff          # on what the branch changed
```

- **It starts the app where none is running,** as itself by its command
  [`neojac desktop`](#neojac-as-an-app), and hands it the project. It prints what was opened,
  `<project> is open at <address>`, with `A window of Neojac's shows it.`, and ends with status
  0. A browser given the address shows the same page.
- **The app shows the project in its window in front,** which goes to it from the project it
  showed; that one stays open, in [the pane of sessions](#what-it-opens). The app makes a window
  where it has none.
- **A project the app shows already is brought forward:** `The window of Neojac's that shows it
  is brought forward.` No second window and no second server is made for it.
- **A project that is served already is shown as it is.** Where a `neojac code` in a terminal
  serves the project and nothing but `--window` is asked for, the window opens on that one's
  page, and the command says `A neojac code serves this project already, at <address>: the
  window shows that one.` Closing the window then leaves that server serving.
- **It takes what says where the page opens** (a layer or a module, `--view`, `--profile`,
  `--diff`, `--base`, `--at`) and `--listen`: a server of its own for what was asked, shown in
  the app's window. With `--secret`, `--address`, `--record` or `--page` it is refused: `--window
  shows the page on this machine: it goes with no --secret, --address, --record or --page`.
- **What cannot be shown is said in the terminal,** as `neojac code` says it, with status 1: a
  word that names no layer and no module, and `code: the window cannot be shown:` with the
  reason where there is no display.

### neojac as an app

A release is also an app: `Neojac.app` on macOS
([Install](../start/install.md#the-app-on-macos)), Neojac in the desktop's menu on Linux,
which a Debian package installs ([Install](../start/install.md#the-app-on-linux)), and
`Neojac.exe` on Windows, which a setup program installs
([Install](../start/install.md#the-app-on-windows)). The app is
neojac itself, the same file, run as its command `neojac desktop`.

```text
neojac desktop [<directory>]...
```

- **What a desktop starts for the app runs that command.** The menu's entry on Linux runs
  `neojac desktop`, and `Neojac.exe` on Windows starts `bin\neojac.exe desktop`. macOS starts a
  bundle's program with no arguments, so `Neojac.app` says it in its `Info.plist`
  (`LSEnvironment`, [`NEOJAC_DESKTOP`](../reference/environment.md#set-by-neojac-for-what-it-runs)),
  and neojac takes the variable out of its environment as it starts. A terminal runs the
  command as it runs any other.
- **A file's name says nothing of what neojac is.** The program in `Neojac.app` is named
  `Neojac`, and is the command line by that name as by any other: run in a terminal, through a
  link, or by a part of neojac that starts its own file again, as Clang's driver does to
  assemble, it does what its arguments say.
- **With no directory it opens the project opened last,** by the app or by `neojac code`. Where
  none has been opened yet, and where the one opened last is no longer there, it shows
  [the welcome](#the-welcome-no-project). A project that cannot be opened is said at the top of
  the welcome.
- **A directory it is given is opened** as a project, and a file names the directory it is in:
  a folder opened with Neojac from a file manager, and one dropped on the app's icon. An option
  is refused, as a command refuses one it has not.
- **A window shows one of the open projects at a time.** [The pane of
  sessions](#what-it-opens) lists them, and a click there takes the window from one to another.
  A project that is opened, from a page, from a menu, by a folder dropped on a window, by
  `neojac code --window` or by a second start, is shown in the window that asked for it, or in
  the window in front where none did. The window goes to it, and the project it showed stays
  open. A window is made where the app has none, and by **File > New Window**. A file that is
  dropped opens the folder it is in.
- **Each open project has a `neojac code` of its own,** which the app starts when the project
  is opened, or first shown after the app starts, and ends when the project is closed and no
  window shows it. It runs whether a window shows the project or not: an agent goes on working
  in a project you are not looking at, and the project's row says so.
- **A project whose `neojac code` stops takes no window with it.** The window goes to another
  open project, or to the welcome, which says `neojac code stopped in <project>.`
- **One Neojac runs for a user.** A second start, and `neojac code --window`, find the one that
  is running, hand it what they were asked to open and end; the one that is running shows it in
  its window in front, or brings forward the window that shows it already. A start with nothing
  to open brings the app forward.
- **A Neojac whose windows a tool shows is one of its own.** Started where `JAC_DEV_FRAMED`
  names a tool ([A program's windows](#a-programs-windows)), as the App card starts it, it
  neither finds the Neojac that runs for you nor is found by it: its windows are that tool's
  to draw, and it ends when the tool does.
- **The welcome is shown where a window has no project to show,** on a `neojac code --welcome`
  the app starts for it. A project opened from it takes its place in the window, and **File >
  Welcome** shows it there again.
- **Closing the last window** ends the app unless you choose **Keep running** during a turn.
  The app remembers open projects for the next launch.
- **It takes the environment of your shell.** An app the Finder or a desktop's menu starts has
  none of what a terminal's shell sets: `PATH` for one, by which an agent finds `git`, `node` and its own tools.
  The app starts your shell as a terminal does (a login, interactive one), takes the environment
  it ends up with, and runs its servers, its agents, its builds and its apps with that.
- **`neojac` is on that `PATH`.** Where your shell finds no `neojac`, the app adds its own to the
  end of `PATH`, by a link in neojac's store, so that an agent that runs `neojac check` or
  `neojac build` runs the app's program. A `neojac` your shell does find is left the one it finds.
- **What it and its servers say is kept** in `app.log` in neojac's configuration directory,
  written anew each time the app starts. A project that cannot be opened is said in the window
  it was asked from.
- **On Windows `Neojac.exe` is a program of its own,** which starts `bin\neojac.exe desktop`,
  the one file, with no console window: Windows opens a console for a console program, which a command
  line must be. Its shortcut in the Start menu is the one setup writes. The `PATH` the app adds
  is its `bin`.
- **The command line is the same file.** A link to the app's program, somewhere on `PATH`, is
  the command line with no second copy of neojac
  ([Install](../start/install.md#the-app-on-macos)); the Linux package installs that link, as
  `/usr/bin/neojac`, and on Windows it is `bin\neojac.exe`.

### The app's bar and menus

A window of the app's has no title bar of the platform's: the page's own bar is the window's,
in the page's theme, dark or light ([webwindow](../library/webwindow.md#a-bar-the-page-draws)).

- **On Windows and Linux the bar holds the menus,** after the app's mark, and at its right the
  buttons that minimize, maximize and close the window. The window is moved by the bar, and a
  double click on it maximizes the window or puts it back.
- **In a narrow window the search box lies under the bar's row,** across the window, so the
  menus, the workspace buttons, and the window's buttons stay where they are
  pressed.
- **The menus are opened by a click, by Alt with a menu's first letter, and by F10;** on
  Windows by Alt alone too. The arrow keys go from one menu and one item to the next, Enter
  chooses, and Escape closes.
- **On macOS the menus are at the top of the screen,** and the window's close, minimize and
  zoom buttons stay where they are, over the left of the bar.

`Ctrl` below is `Cmd` on macOS.

| Menu | Item | What it does |
|---|---|---|
| File | New Project... (`Ctrl+N`) | The page's dialog that makes a project ([above](#what-it-opens)), which this window then shows |
| | Open... (`Ctrl+O`) | The desktop's folder chooser; this window shows the folder chosen |
| | Open Recent | The projects opened last, each by its name and its path; this window shows the one chosen |
| | Open in WSL | On Windows, where there is a WSL distribution: each one by its name, with a check on the one this window is in; this window shows the welcome of the one chosen ([Projects in WSL](#projects-in-wsl)) |
| | Welcome | [The welcome](#the-welcome-no-project), in this window: Windows' own, from a distribution's too. Off where the window shows it |
| | New Window (`Ctrl+Shift+N`) | Another window on this window's project: two views of it, two of its sessions, or, once one of them goes to another project, two projects side by side. Off where the window shows the welcome |
| | Close Window (`Ctrl+W`) | Closes the window |
| Edit | | Undo, Redo, Cut, Copy, Paste, Select All, in the page |
| View | Layers, Spaces | The picture the page shows, with a check on the one shown. Off where the window shows the welcome, which has no picture |
| | Light Theme | The page's theme, checked when it is the light one |
| | Reload, Actual Size, Zoom In, Zoom Out, Full Screen | The window's own ([webwindow](../library/webwindow.md#menus)) |
| Window | Minimize, Maximize | The window's own |
| | each window | By the name of the project it shows, with a check on this one; choosing one brings it forward. macOS lists them itself |
| Help | Documentation (`F1`) | The page's reader of the documentation |
| | Check for Updates... | Runs `neojac update` and says its first line at the top of the window |
| | About Neojac | The app's name and version. On macOS it is in the app's own menu |

A project opened from the page (its list of projects, or the dialog that makes one) is shown in
the window it was asked in as well, and the project the window showed stays open in the pane of
sessions.

### Closing a window, and a release that is ready

- **Closing a window ends nothing while another is open.** The projects stay open, each with its
  `neojac code`, and their agents go on working.
- **Closing the last window while a turn is running** offers **Keep running**,
  **Stop and close** and **Cancel**. Keep running closes the window and leaves the
  project servers and their agents running. Open the desktop again to return to an
  active conversation, including any question or permission request waiting for you.
  Once all turns finish, the app exits if no window is open. Stop and close ends the
  turns, project shells and any app running in a project’s App card. Cancel leaves
  the window open.
  A project server started separately from a terminal keeps its own lifetime.
- **A release that is ready is said at the top of every window:** `Neojac <version> is ready.
  Restart to use it: it takes over when no other neojac command is running.`, with **Restart**.
  The app looks for one as it starts and once a day while it runs ([update](update.md#an-app)).
- **Restart** closes the app's windows, ends its servers and starts the app again on the
  projects the windows showed, the one in front last, so its window shows that one; the release
  takes over as that start begins. Where a turn, project shell or app is running it
  asks first, as closing does. Where another neojac command is still running, the app comes
  back as it was and the line stays: the release takes over once none is.

### The app in the system

A release of the app tells the system of itself as it starts, and again whenever what it told
has changed: where its program is now, so that an app whose folder has moved is found where it
is, and the projects it opened last. A neojac built from source tells nothing.

- **On Linux it writes its own entry for the desktop's menu,** `dev.neojac.app.desktop` under
  `$XDG_DATA_HOME/applications` (`~/.local/share/applications`), with its icon under
  `icons/hicolor` beside it. So Neojac is in the menu however it was installed, by a package or
  as the one file. The entry stands over the one a package installed, and names its program
  as `TryExec` too, so that a menu leaves it out once the program is gone.
- **Its recent projects are the entry's actions,** which a launcher shows for the app's icon:
  each by its name and its path, shown in the app's window when chosen.
- **A folder given to it is opened:** the entry runs `neojac desktop` with the folders it is
  given, so one dropped on the app's icon where a launcher allows it, and one opened with
  Neojac, is opened and shown.
- **A file manager offers Neojac for a folder** (Open With) where the desktop names what opens
  folders by default: a `mimeapps.list`, the desktop's own or yours, that gives `inode/directory`
  an application that is installed. Only then does the entry say it opens folders, and the
  desktop's index of what opens what is made again with `update-desktop-database`, where that
  is installed. A user's entry comes before the system's in the order a desktop falls back on,
  so where no default is named, an app that says it opens folders becomes what opens them:
  there Neojac leaves folders to your file manager.
- **On Windows it adds Open with Neojac to a folder's menu in Explorer,** and to the menu of a
  folder's background, for you alone (`HKCU\Software\Classes\Directory`). What opens a folder
  by default is left as it is. The app's uninstaller removes it
  ([Install](../start/install.md#the-app-on-windows)). A folder dropped on `Neojac.exe` is
  opened.
- **On Windows its recent projects are in its jump list,** under Recent: the menu of its button
  in the taskbar, and of its entry in Start. One you take out of the list stays out, and where
  you have turned recently opened items off Windows shows none.
- **On macOS the app says it opens folders,** as one of the apps that can and never as the one
  that does by default: the Finder offers Neojac under Open With for a folder, and a folder
  dropped on the app's icon in the Dock is opened. Its recent projects are in the menu of its
  icon in the Dock, and under Recent Items in the Apple menu.

### Projects in WSL

On Windows the app opens, makes and clones projects in the Linux distributions of the Windows
Subsystem for Linux, as it does projects on Windows itself. There is nothing to install in a
distribution first.

- **The app finds the distributions** registered for you: the WSL 2 ones that are installed,
  the default one first. Docker Desktop's own are left out. Where there is none, nothing of
  this is shown.
- **The welcome offers each one:** **Projects in Ubuntu (WSL)...** takes the window to that
  distribution's own welcome, which lists the projects opened there, makes one, clones one and
  opens a folder, all by Linux's paths. **Projects on Windows...** there goes back. **File >
  Open in WSL** does the same from any page.
- **A project in a distribution is served by a neojac in the distribution:** a `neojac code`
  of Linux's, which the app starts there with `wsl.exe`. Its builds, its git, its agents and
  its language server are Linux's, with the tools the distribution has, on Linux's own file
  system: none of them reads the project through `\\wsl.localhost`. The window shows that
  server's page, at an address on `127.0.0.1` that WSL forwards.
- **A folder in a distribution is such a project however it is opened:**
  `\\wsl.localhost\Ubuntu\home\you\proj`, or the same under `\\wsl$`, chosen with **File >
  Open...**, opened with Neojac from Explorer, given to `neojac desktop`, or clicked under
  Recent, where Windows' welcome lists it beside the projects on Windows.
- **The app puts its own release for Linux into the distribution,** the first time a project
  or the welcome of that distribution is opened, and again once the app is a newer release.
  For a publicly readable release the app downloads
  `neojac-<version>-linux-<machine>.gz` from its release, checks it against the release's
  `.sha256`, and writes it to `~/.local/share/neojac/app/<version>/neojac` in the distribution
  (under `$XDG_DATA_HOME` where that is set), taking away the version it put there before.
  For private or offline setup, put the matching Linux archive, checksum and release
  manifest in a Windows directory. Set `NEOJAC_RELEASE_DIR` to that directory before
  starting the Windows app. It uses the [same checks as a cross-build](build.md#--target-building-for-another-platform).
- **Every window says how far that is,** under its bar, with a bar that fills: `Starting
  Ubuntu...`, `Fetching neojac <version> for Ubuntu: 120.0 of 310.4 MB`, then `Putting neojac
  <version> into Ubuntu: ...`. Network downloads resume after an interrupted connection.
  The Windows [store](store.md) keeps the verified command from either source, so
  another distribution can use it offline.
- **A project in a distribution is opened while you go on.** What asked for it is answered at
  once, and the window goes to the project when its server is up; `neojac code --window` run in
  such a folder prints `Neojac is opening it, in a distribution of the Windows Subsystem for
  Linux.` and ends.
- **Nothing is needed in the distribution but its shell,** with `cat`, `chmod`, `mv` and `wc`:
  no `curl`, and no neojac of its own. A neojac you installed there is neither used nor
  changed, and the app's is on no `PATH`.
- **What cannot be done is said under the window's bar,** and nothing is started: a folder
  that is not there, a distribution on a machine neojac has no Linux release for, one that
  cannot run the release (`Alpine cannot run neojac <version>: ...`, as a distribution built on
  musl cannot), a release that cannot be fetched.
- **Windows' welcome makes and clones on Windows.** A directory of a distribution named there
  is refused, with where to do it: `<directory> is in Ubuntu, a distribution of the Windows
  Subsystem for Linux: a project is made or cloned there from Ubuntu's own welcome, which File
  > Open in WSL shows.`
- **A folder chosen from a distribution's page is one of that distribution.** The chooser is
  Windows' own, opened on the distribution's files, and what is chosen is told to the page as
  Linux names it. A folder of Windows, or of another distribution, is refused: `<folder> is not
  in Ubuntu: what Ubuntu's page asks for is a folder of Ubuntu's.`
- **The App card waits for Windows to reach the preview port.** A server can be ready inside
  the distribution before Windows forwards its port. The card uses `localhost` so a preview
  forwarded over either IPv4 or IPv6 can open, including Expo's web preview.
- **The servers in a distribution end with the app,** as its others do, and a distribution's
  welcome ends when no window shows it.
- **A Neojac built from source has no release to fetch,** and says so.
  [`NEOJAC_WSL_NEOJAC`](../reference/environment.md#read-by-neojac) names a neojac in the
  distribution for it to start instead.

### What the app keeps

In neojac's configuration directory, beside the list of projects:

| File | What it is |
|---|---|
| `app.lock` | A lock the app holds for as long as it runs, by which a second start knows one is running. It ends with the app however the app ended |
| `app.json` | Where the app that is running is asked: an address on this machine and a key made at its start, readable by you alone |
| `app.log` | What the app and its servers printed, of the app's last run |
| `preferences.json` | Desktop settings shared across projects, including how Jac modules open |
| `welcome/` | The directory [the welcome](#the-welcome-no-project) is served from. neojac keeps nothing in it |

A Neojac whose windows a tool shows keeps its own three, named for the tool (`app-<port>.lock`,
`.json`, `.log`), and takes them away as it ends. What one that was ended before it could left
there, the next Neojac to start takes away.

A `neojac code` the app starts in a WSL distribution ([Projects in WSL](#projects-in-wsl)) reads
no `app.json`, which is Windows': it is started with pipes for its standard input and output
([`NEOJAC_CODE_FOR=pipe`](../reference/environment.md#set-by-neojac-for-what-it-runs)), says on
them what it serves, asks the app through them what any server asks it, and ends when they
close. The app's key never enters the distribution.

A page in a window carries its window's name in its address (`window=`), beside the key. What
it asks of its window (that it close, that the app restart, what its menus should check) it
asks its own server, as it asks everything ([`window_told`](#what-the-page-asks)), and the server
asks the app by the key in `app.json`. With what its menus should check it says which project it
shows and whether its window has the focus: that is how the app knows the window in front, and
how a window that was told where to go before its page had loaded is told again (`goes`). A
project the page opens or closes it asks of its server the same way
([`projects_told`](#what-the-page-asks)), which asks the app to show it in that window, or tells
it the project is closed. The welcome asks the same way for the desktop's folder
chooser, whose folder the app then opens, and a field with **Browse...** for the chooser opened
on the directory it names, whose folder the app tells the page (`picked`). What the page says
to the window itself (an item chosen from the bar's menus, a button of the bar, that the bar is
dragged) it says to the web view, and no server hears it. The app tells a page what a menu's item chose by the
`webwindow` event
([webwindow](../library/webwindow.md#menus)). A page in a browser carries no window's
name and hears none of it.

## What it takes

```text
neojac code [<layer> | <module>] [--listen <address | port>]
neojac code --window [<layer> | <module>]
neojac code --welcome [--window] [--listen <address | port>]
neojac code --view spaces [--profile <profile>]
neojac code [<layer> | <module>] --diff [--base <revision>]
neojac code [<layer> | <module>] --at <revision> [--diff]
neojac code --secret <file> --workspace <name> [--origin <origin>]... [--address <address>]
neojac code [--app-listen <address | port>] [--app-address <address>]
neojac code --record <directory> [--at <revision>]
neojac code --page <directory>
```

| Argument | The page opens on |
|---|---|
| none | The project's layers |
| a layer's name | That layer, opened |
| a module's name, as wires write it (`core.clock`) | That module, with its code |
| `--view spaces` | The spaces, as the unnamed `graph spaces` block arranges them |
| `--profile <name>` | The spaces, as that profile does |
| `--diff` | [What has changed](arch.md#what-has-changed---diff) since the branch left the main branch, marked |
| `--base <revision>` | What changed, and the steps of the history, counted from that revision |
| `--at <revision>` | The project as it stood at that revision |

`--listen <address | port>` says where the page is served (`127.0.0.1:8090` when not given; port 0
is any free port). A port alone is that port at `127.0.0.1`: `--listen 9090`. An address is a host
and a port, `0.0.0.0:9090`. Anything else is refused (`--listen takes an address and a port, as
127.0.0.1:8090, or a port alone, not localhost`), and so is a port past 65535. There is no `--port`
and no `--host`: either is answered with `--listen`.

`--window` shows the page in [a window of its own](#in-a-window-of-its-own), and `--welcome`
opens [the welcome](#the-welcome-no-project) and no project.

`--secret`, `--workspace`, `--origin`, `--address`, `--app-listen` and `--app-address` are for
[running it for someone else's browser](#hosted-for-someone-elses-browser), `--page` for
[its host's page](#the-page-apart-from-its-server), and `--record` for
[a recording](#a-recording-a-project-with-no-server).

## The picture and the code

- **Click a box to select it.** The diagram highlights its direct dependencies and the boxes
  that depend on it. Select a layer or module to read its description.
  Click another box to switch selections. Click the background or press Escape to clear the
  highlights and close the description. The URL records the selection (`chosen=layer%3Acore`).
  - **A double click on a layer or a module opens it:** the picture becomes the picture of what
    it holds. The line of crumbs at the top left of the picture, under its bar, says where it is,
    and each part of that line goes back.
  - **From the keyboard,** Enter on a box opens it, or chooses it where it does not open, and
    Space chooses it.
- **The picture's bar**, above the crumbs, holds what the picture shows: **Layers** and
  **Spaces**, the profile and **Changes**. Layer details sit inside the canvas.
- **The picture is a canvas.** A drag moves it, and so do the wheel and two fingers on a trackpad;
  a pinch, or the wheel with Ctrl or Cmd held, zooms where the pointer is. At the lower right,
  `−` and `+` zoom, the percentage fits the picture so that it reads (a tall one to its width),
  and the frame beside it shows the whole picture however small. A double click on the background
  fits it again. At maximum zoom, zoom in again over a box with an arrow to open it,
  or select it and press the plus button. At minimum zoom, zoom out again to go up
  one breadcrumb. Until you move the camera, the picture stays fitted as the window,
  panels and cards change.
- **One picture becomes the next.** A box that is in both moves to its new place and takes its
  new size and colors, a line that still joins the same two boxes is routed anew as they move,
  what is gone fades and what is new comes in last. A layer opened grows out of its box, and
  going back folds it into that box again. Filtering declarations or resizing the window
  positions the nodes immediately. Turn on **Reduce motion** in Settings or in your system
  preferences to skip transitions between pictures.
- **A legend at the lower left says what the picture's marks mean:** the bar at a box's edge
  that tells a layer from a module, a space or an app, a dashed box, a box across the width, the
  chevron of a box that opens, a solid arrow and a dotted one, lines that join, the words beside
  an arrow, the colors of what has changed and what a change does not reach, and the outlines of
  the box whose code is shown and of where an agent is. It lists only the marks the picture shown
  has, each drawn as the picture draws it, so it changes with the picture. The list starts folded to keep the diagram clear.
  Click **Legend** to open or close it. The page remembers your choice.
- **Hover over an arrow** to see which box imports names from the other, how many names
  it imports and which rules allow the import. Thicker arrows carry more distinct names.
  Click the arrow to list the names and read the rules. A shared line lists imports for
  all its branches. Press Escape or click elsewhere to dismiss the list.
  - **Click an imported name** to follow it to its declaration. For a Jac function with an
    inline body, this opens the function graph. An external name can lead to its import.
- **Find** looks up a layer, module or wired name as you type. Press `/` to focus it.
  Opening a module shows its declarations. A name takes you to the provider.
- **Layers and Spaces** switch the view, in a project of more than one space, and a project
  with profiles has a list of them.
- **Layer summaries** appear in the diagram. Hover over a layer or focus it with the
  keyboard to see its contents.
- **A layer opened says what it is for**: where it has a docstring, a card holds its name, its
  summary and the rest of the docstring as Markdown, which **Less** folds and **More** opens
  again. A layer that is chosen takes the card's place until nothing is chosen.
- **Changes** always carries the lines added and removed since the revision it compares with,
  whatever is shown. Pressed, it marks [what has changed](arch.md#what-has-changed---diff) on the
  picture. Hover over **Changes** to see the comparison point and file count.
  - Toggle **Changes** while exploring a Jac module or body to keep your place.
    The same marks follow you from a module to a declaration and into a body.
    An amber `~ +8 −2` means eight lines were added and two removed. A type’s totals
    include its methods, even when their bodies live in annexes. Green marks new
    code. Inside nodes, a green plus and a red minus identify added and removed lines.
  - Click a card’s change count to jump to its first change, including changes in
    implementation annexes. Use **Previous** and **Next** or press `p` and `n` to visit each change in the current project,
    layer or module. Press `[` and `]` to move by file, or choose a file by module.
    Files appear in dependency order. The counter shows your place in that order.
  - For files such as `archwire.jac`, the source pane folds unchanged lines between
    changes. Click a fold to open it or select **Whole file**.
  - The card of an arrow lists the names it gained and lost, and a click on an arrow that is new
    or changed shows its wire in `archwire.jac`.

  `neojac code --diff` opens the page with it on.
- **Settings → Code → Open Jac modules as** lets you choose **Program graph**
  (the default) or **Source code**. The choice applies to the current file when you
  close Settings and to modules you open later. Source code opens the original
  source pane alongside the wiring diagram. In both Code and Files, the source pane
  renders a scrolling window for large files. The language server still sees the
  entire working Jac file. Switching to Swarm and back keeps your reading position
  when the project is unchanged.
- **Double-click a Jac module** or press Enter to open it in your preferred view.
  In the program graph, each archetype’s node lists its fields. Its methods and abilities branch off as
  separate nodes. Filter by name or signature to narrow the picture.
  The toolbar stays in place as you explore. Use the breadcrumbs to return to an
  enclosing type, module or layer. **Wires** shows the module and its dependencies.
  Project search lists matching nodes in the current picture first. Choose a result
  to select the node and bring it into view.
- **Click once to select a node. Double-click or press Enter to open it.** Open an
  archetype to focus on its members, or open a function, method or ability to see its body, including
  an implementation in an annex. Read the highlighted statements from top to bottom.
  A single click on a name selects its statement. The highlighted wires show where
  control comes from and where it can go next. Selecting a declaration traces its
  connection back to its parent, even when the parent is off screen.
  Choose a label on a connecting line to emphasize that path. Use the minus button
  to fold a region. **Body** and **Finally** appear side by side. The dashed
  **Finally** connector marks cleanup that runs whenever the try statement exits,
  including on an early return.
  The graph shows the source structure. It does not trace an actual execution.
- **Hover over a name** to inspect it. Double-click to see its declaration, with the
  owning archetype in view. Ctrl-click or Cmd-click for its definition, or Alt-click
  for implementations. Double-click `spawn` or `visit` for the
  abilities that may fire. Right-click a name to find references or go to its type.
  Drag to pan. The legend follows the current picture. Zoom, fit and background preferences
  apply to declarations and bodies too. Back or Escape restores the
  previous view, including its filter, zoom and folded regions.
- **History** opens Jac declarations and bodies at the selected revision. Follow a
  definition to see it in that revision. Use **Repo → Files** to read a whole file.
- **The page follows the project.** It asks the server each second whether a file it read has
  changed, and the server reads the project again when one has.
- **A wiring error is drawn where it is.** `neojac code` does not refuse a project with errors: it
  draws the wire or the box in red. `neojac check` prints each error with its code and its place.
- **The page loads nothing from anywhere else.** Its code is a Jac program, compiled for the
  browser when neojac is built, and it is served from the same address as the picture, or by
  [its host](#hosted-for-someone-elses-browser).

The program graph and file reader share [the language server](lsp.md) started by
`neojac code`. Moving between declarations and bodies in the same program keeps its
analysis active. You can follow a unique declaration and its `impl` in either direction
while the program is being checked. A use inside a body can still wait for the
compiler to resolve it. The first **Find references** request starts indexing the
project's other programs. Other languages have syntax highlighting without Jac language
services. Only files of the project and of neojac's runtime are shown.

## Workspaces

The pressed button on the right of the top bar shows which workspace is open.

| Button | Shows |
|---|---|
| **Code** | The picture with its code, and one session's conversation beside it. It is what the page opens on |
| **Studio** | [JacGame Studio](#jacgame-studio), in a project that uses JacGame |
| **Swarm** | [The swarm](#the-swarm): the sessions' conversations side by side, in place of both |
| **Repo** | [The repository](#the-repository): its changes, files, history and branches, and its host's pull requests, issues and runs, in place of both |
| **Docs** | [The docs](#the-docs), in place of the picture |

## JacGame Studio

A **JacGame** game is one program that runs in a Vulkan window and in a WebGPU page.
To start your own, see [Making games](games.md). To see what it can do, open an example
directory in Studio, select an app and choose **Run**.
You can also run `neojac dev` followed by the app name in that directory.

| Game | Directory | Native Vulkan app | Browser WebGPU app |
|---|---|---|---|
| Star Catch | `examples/starcatch` | `starcatch` | `starlight` |
| Cube Shooter | `examples/cube_shooter` | `shooter` | `bullseye` |
| Perihelion | `examples/perihelion` | `perihelion` | `observatory` |
| Greywake time trial | `examples/greywake` | `launch` | `greywake` |
| Beacon Sound | `examples/greywake` | `beacon` for interactive flight | `passage` for the camera tour and cockpit flight |

Both apps of a game run the same program and import the same modules. The page adds
[`jacgame.player`](games.md#in-a-page-jacgameplayer), which plays it.

For a small native game, start with [Hold the Light](#a-2d-canvas).
For Rocket Arena, follow **Run it** in `examples/jaclang_org/README.md`
and open **Tech demo** on the local site. For Vulkan, run
`neojac dev rocket` in `examples/jaclang_org`.

**Studio** appears beside **Code** in a project that uses JacGame, as soon as a module
imports it. **Settings → Workspaces → JacGame Studio** offers it in every project, or never.
To start here each time, choose **Studio** in **Open projects in**: other projects open in
Code. Opening Studio leaves the decision to run a project to you. When an agent you follow
starts a game, Studio opens by itself.

The running game fills the window and everything else floats over it. You watch an agent
work in the game itself, point at what you want changed, and decide what to keep.

| Where | What it does |
|---|---|
| Top left | Stops or runs the app and shows what it prints. |
| Top middle | **Direct** selects, moves and points at things. **Play** hands the keyboard, the mouse and the whole view to the game, and **Escape** comes back. The bars at the sides fade while you play: point at one to see it. |
| Top right | **Follow agent**, the camera and overlays, the conversation, and the **Details** drawer. |
| The prompt | Tells the agent what to change. It carries what you selected, the spot you clicked and the changes you made since it last spoke. |
| The strip | One picture for each step of the scene, with **Undo**, **Redo**, a replay of the build and **Save**. |
| The transport | Plays, scrubs and steps the recorded run or the camera sequence, and captures a take. |

#### Watching an agent

An agent changes the [scene](#authoring-a-scene) of a running game one step at a time.
For each step the camera flies to what it is changing, the object glows and carries the
agent's tag, and a caption says what the step does and why. Its picture joins the strip.

When the step changes an asset, Studio opens [that asset](#one-asset-by-itself): the material on its ball,
the walk on its model, the sound's wave. The fields it changed glow. When the agent goes on to
something in the world, so does the view.

**Take over whenever you like.** Move the view, open something else or change a value, and following
pauses while the agent goes on. A chip says where it is, **Agent is on** *hero walk*. **Rejoin** takes
you there. A value you set while the agent works is yours for that turn: an edit of the agent's leaves it
as you set it, and the agent is told so.

Under the caption a small terminal shows what the agent is really running: each command and
the last lines it printed, and each edit with some of the lines it changed. A command's output
comes as it is printed when the agent's program sends it so, and when the command ends
otherwise. The button in its corner folds it away, and it stays as you leave it.

While a game is built for the first time, the view says **Building** and its name over a small
terminal of its own: the `neojac dev` command, then each stage of the build with how long it has
taken. It gives way to the game.

An agent also writes the game's code: its models, components and rules. A bar runs across
the top of Studio while that builds, and the world keeps running until the new build is
ready. Studio then compares it with the one before. The camera visits what is new, a caption
names it (**New: Windmill, Bridge**), and the strip gets a picture of it. A build or a saved file that
changed an asset opens it (**Changed: fire**). The builds before
it stay in the strip: choose one to fly to what it added. If a build fails, the last one that
worked stays in view and goes on running, **Build failed** stands beside its name, and a card
lists the errors: choose one to open its file at the line. A scene file the game cannot use is
listed there too, and the scene before it stays in view. A game that draws a
[`Level`](games.md#a-level-jacgamelevel) shows a change to its scene file as soon as the file is
saved, with nothing to build. **Ask the agent to fix it** hands
the failure to the agent when it is not already working.

When the turn ends, a card names what changed. **Before** and **After** switch the world
between the two. **Side by side** plays the same moments of both, of the world or of the asset that is open. **Keep** accepts the
change and **Drop** returns the scene to where it was. Dropped steps stay in the strip,
**set aside**, until you remove them.

#### Pointing and changing things yourself

These work in a game that has a scene and [says where its camera is](#studio-wire-contract).

| To | Do this |
|---|---|
| Select | Click an object. Its name joins the prompt. **Shift**, **Ctrl** or **⌘** adds another, and a drag, a copy or a removal then takes them all. Lights, sounds and other things with no model show a small icon to click. |
| Point at anything else | Click it. **This spot** joins the prompt, and the agent gets a picture with the place you clicked. |
| Move, turn or size | Drag the object or a handle. From above an object slides over the ground. When you look nearly level it moves up, down and across. **W**, **E** and **R** choose the tool. Hold **Ctrl** or **⌘** to snap. |
| Look around | Drag empty space to orbit, **Shift**-drag to pan, scroll to go nearer. Right-drag looks around, and with it held **W**, **A**, **S**, **D**, **Q** and **E** fly. |
| Look at the selection | **F**, or double-click. |
| Duplicate, remove or group | **Ctrl** or **⌘** + **D**, **Delete**, and + **G** to put what is selected under one new entity. The copies are what is selected after a duplicate. |
| Undo, redo, save | **Ctrl** or **⌘** + **Z**, with **Shift** to redo, and + **S**. |
| Write to the agent | **/** goes to the prompt. |

A drag is one step in the strip. An edit shows at once and the run goes on from the moment
it had reached: the game plays its recorded input again under the changed scene, between
frames. Choose any step to show the scene as it was then. A
change made from an earlier step starts a branch, and the steps you left are set aside.
Nothing reaches the file until **Save**. When the game is built again, Studio makes the
changes you have not saved on the new build too, each as its own step. If one no longer
fits, because the object it changed is gone, a notice names it. Studio refuses to save when the file changed on
disk after the game read it. Saving leaves the game running, with its history.

A native game draws in Studio too, at the size of the view. Its own window stays out of the way
until **Play**, which brings it to the front, and goes again when you come back.

#### Details

Press **I** or choose **Details** for the drawer. The world stays in view beside it.

| Section | What it holds |
|---|---|
| Scene | The scene's entities under the name of its file, then the other objects the game lists. **Add…** puts a light, a sound, a decal, a sky, a terrain or one of the game's own components where the camera is looking. Select an entity to edit its name, placement and components, to add or remove a component, or to copy it, add a child or remove it. What is in a [placed scene](games.md#scenes-in-scenes) is listed while that or a part of it is selected, and [is changed there](#scenes-in-the-scene). With several selected, a field shows what they share and an edit changes them all. |
| Assets | A picture of each asset of a [`Level`](games.md) under its kind, how many times the scene uses a model, and **New** on those the last build added or changed. Choose one to [open it by itself](#one-asset-by-itself), or drag it into the world. Then mesh triangle counts, buffer sizes, surface properties and shared colors, the GPU passes with their bindings, and the project's files. Preview an image, audio clip or video the browser supports, up to 12 MiB. **Open file** takes you to Repo. |
| Play | The sequence's tracks, the events of the run, the next objective and your takes. Click a crossing time to rewind. **Open rules** shows the source. |
| Build | Build status, draw counts, memory, frame intervals and GPU pass times. **Frame interval p95** and the graph use time between frames, including browser scheduling. The budget comes from the game's tick rate. **No timestamp** means the device did not report a duration for that pass, and a zero is a measured value. |

A game without a scene keeps its own camera and controls, and the drawer inspects it.

#### Assets and importing

A [`Level`](games.md#assets) reads its models, materials, images and sounds from the project's assets
folder. In **Assets**, choose **Import…**, or drop the files on the world.

- **A model from another tool** is kept as you made it, and Studio writes a `.glb` of the same name
  beside it. It reads `.fbx` and `.obj` itself. For a `.blend` it runs the Blender installed on this
  machine, or the one the `BLENDER` environment variable names. Without Blender, export glTF there and import that.
- **Save the model in its own tool and the game shows it,** with nothing to import again. Studio watches the model
  files of the folder while the project is open. It does not watch the `.mtl` file or the images beside
  a model, so save the model itself after you change those.
- A `.glb` you replace with your own is left alone. A notice names images that were not found.
- Commit both files. A build reads only the `.glb`, so a machine without Blender can build the game.

**New material** makes one, and **New effect…** starts a stream of particles from fire, smoke, sparks and
others. Drag a material onto an object to put it on, an image onto a field of a material, and a model, an
effect, a sound or a scene into the world.

What you make or change in an asset is one of the scene's steps, like any other: it has a picture in the
strip, **Undo** takes it back, and **Save** writes it with the scene. The notice after a save names each file.

#### One asset by itself

Choose an asset in **Assets**, or **Open** beside a field that names one. It stands alone in the running
game, drawn by the game's own renderer, and **Details** has its fields and where it is used. A change
shows there and on everything that uses it. **Escape** goes back to the world. Drag to turn it, scroll
to go nearer, and press **F** to fit it to the view.

| Asset | What you see | What you can change |
|---|---|---|
| Material | It on a ball, a cube, a floor or one of the game's models | Its fields and images |
| Model | It lit, or its triangles, its normals, a checkerboard or its skeleton, with a person of 1.78 metres to compare. Its clips play | Its [fitting](games.md#assets): size, turn, place, a material for each part and what is bumped into. **Make an act graph** starts its `.moves` |
| Image | It flat, one channel of it, repeated, or its smaller copies | **Crop** and **Resize** it, keep it as PNG or as KTX2, and **Combine channels** of up to three images into a new one |
| Moves | The acts as a graph while the model plays them, with a slider or a button for each value the rules would set | Drag from one act to another for a turn. Choose either for its fields, and blend clips along a value |
| Effect | It running, slower if you like, or moved around to see its trail | Its fields. Draw size and alpha over a particle's life, and pick its colors |
| Sound | Its wave. **Space** plays it, as near or as far as you stand | Drag its ends and its fades. **Trim silence** and **Level it** |
| Sky | It around a model and three balls, or laid flat | Its brightness and where its sun is, on the `Sky` that shows it. **Match the sun to it** lights the game from the image's sun |
| Scene | It alone, and its entities | [Everything in it](#scenes-in-the-scene) |
| Font | Your text at the sizes a game writes | **Use it for the game's text** asks the agent. It names the letters it lacks |

**Studio does not model, rig or paint textures.** **Open in Blender**, or in the tool the original came
from, opens the file it was made with. What you save there shows here.

The prompt carries the asset that is open. Click a spot on a model, a moment of a clip or an act, and the
agent is told that too.

#### Scenes in the scene

**Make a scene of anything you want again.** Select an entity, and under **Reuse as** choose **Make
scene**. It and what is under it become a scene file in the assets, and an `Instance` stands where they were.
Place it again from **Assets**.

Select a part of a placed scene and say **where a change goes**. **Every one** changes the scene's file, so
every place it is in. **This one** keeps it with this copy. A field that a copy has of its own is marked:
give its value to every one, or make it the same as the others again. **Unpack** makes a copy into plain
entities that belong to no scene. Open the scene from **Assets** to work on it alone.

#### Terrain

**Add… → Terrain** makes flat ground 128 metres across. Select a terrain, in the list of the scene, and press **B**
for its brushes. **Raise**, **Lower**, **Smooth**, **Flatten**, **Roughen**, **Terrace** and **Wear** shape
it, and the paints lay the materials its fields name. **[** and **]** change how far the brush reaches. A
stroke is one step.

**Details** has what works on all of it at once:

- **Shape all of it**: **Rain on** cuts valleys and leaves soil below, **Settle** lets what is too steep
  slide down, and **Smooth** takes the edges off.
- **Paint by its shape** lays a material on every slope or height between two values: rock on what is
  steeper than 35°, snow above 80%.
- **How the ground is shown** colors it by height, by slope or by what is painted.

**Add… → Scatter** covers the ground around it with a model, such as grass, stones or trees.

#### A sequence or a film

Select an entity with a `Sequence` for its timeline. Drag along it to see the entity there while the
game stands still, or choose **Play it here**. Move the entity and press **K** to key it at that second.
Drag a key to another time, or choose it to say how it goes on from there or to remove it. The dotted line
in the world is the path.

**Add… → Film** makes a [film](games.md#films). Look at the world as the shot should, and choose **Shot
from here**: it cuts at that time to a new camera that sees what you see. On a shot that begins at that
time it aims its camera again. Drag a cut to move it. **Through cameras** shows the film as a player sees
it. Add the entities that move in it as tracks, and key them there.

#### What to try

In `examples/greywake`, choose **Studio → beacon → Run** for the native Beacon Sound
flight, or **passage** for the same coast in a WebGPU browser. Click a gate and drag it, or
click the lighthouse and ask for something there. **Fly the channel** runs the pilot.
Choose **Playtest** or **Sequence** in the transport to pick what it plays. In
**passage**, press **Enter** to fly through the gates, **P** for the automatic pilot or
**T** to return to the camera tour. Select **Mooring** in **Assets** at sequence tick 45
to inspect the pass that moves the buoy.

For the time trial, choose **Studio → greywake → Run**. It needs WebGPU
on localhost or HTTPS. If the desktop webview lacks WebGPU, open the address from
`neojac code` in a WebGPU browser. Wait for **North Reach** to appear. The overlay menu
shows **Physics** for the collision shapes or **Streaming** for the terrain resolution.
**Harbor approach** runs its pilot from the start. Playing manually after rewinding
replaces the rest of that run. Choose **Multiplayer** to host or join a local race. While
the server controls the clock, you can inspect and capture. Leave the race to replay the
take with the other boats.

In `examples/perihelion`, select **Orbit** in **Assets** to inspect the compute dispatch.
**Accretion disk** reads the same storage binding to draw the particles. Pause and step
once to advance the orbits by 1/60 second.

#### Takes

**Capture** keeps the frame as a take in this project page. Select it and click the image
to mark a point. A request you send while a take is open carries its picture, selection,
camera, events and measurements, with the input changes through that tick.

Studio keeps the last eight takes in memory. Export a take before closing the page.
Its JSON includes the image, scene data and any recorded inputs.
A camera sequence can be imported without player inputs. Games with
input replay require one input per recorded tick. For an isolated change,
use **Worktree** in a Git project, run the same game there and **Import take**. Choose
**Compare with current** to replay the saved inputs at the original tick, camera and
resolution. Drag the split across the two images. Choose **Keep
proposal** to save the reproduced frame as a new local take when the game
supports it. Keeping a take leaves files and branches unchanged.
Use **Changes** to review the files. Removing a take only removes its local snapshot.

### Games are made with JacGame

The agent that works in neojac's editor makes games and 3D worlds with JacGame, so that Studio can
show them. Where the project imports another engine (`three`, Babylon, PlayCanvas, Phaser, A-Frame,
Excalibur or Kaplay) from npm, or a package built on one (`@react-three/fiber`), the agent's
`app` tool does not start it, and its `check` tool says to take the package out.

- **It holds only for the editor's agent.** `neojac check`, `neojac build` and `neojac dev` accept
  any package, and **Run** on the App card starts the app for you.
- **A project that already had the engine is left alone:** one whose committed `jac.toml` lists it.
- An engine that a page loads by a script's address, and not from npm, is not seen.

### Sharing Jac shaders between Vulkan and WebGPU

Use `shader(stage, kernel(f).code("portable"), ports)` from `jacgame.shader`
to analyze the stage once. In a native build or asset cooker, call
`program.wgsl()` for WGSL source or `program.binary()` for a SPIR-V module.
Both have a `main` entry point. The shader interface section of
`examples/perihelion/README.md` describes each port.

A portable kernel can use f32, `int` and bool values,
[vectors](../accel/vectors.md) of them, plain structs and arrays, `if`, `elif`
and `else`, conditional expressions, `and`, `or` and `not`, `for` loops over a
`range`, `break` and `continue`. It can call helpers, which take and return any
of these and may take the kernel's own tables and index. Tensor elements are
f32. For example, this kernel adds a run of table rows until the total passes a
limit:

```jac
import from accel { tensor }

def reach(i: int, limit: f32, table: tensor[f32, _, 2], out: tensor[f32, _]) {
    total = f32(0);
    for k in range(8) {
        total += table[i * 8 + k, 0];
        if total > limit {
            break;
        }
    }
    out[i] = total;
}
```

A row is a vector, and so is what a helper gives back. This kernel reads the
planets that pull on a point through a helper that takes the whole table:

```jac
import from accel { tensor }

struct Pull {
    has strength: f32 = 1.0,
        softness: f32 = 0.1;
}

def pulled(at: simd[f32, 4], planets: tensor[f32, _, 4], pull: Pull) -> simd[f32, 4] {
    total = simd[f32, 4](0.0);
    for k in range(8) {
        planet = planets.vector(k, 0, 4);
        away = planet - at;
        away[3] = f32(0);
        far = (away * away).sum() + pull.softness;
        total += away * (planet[3] * pull.strength / max(f32(0.001), far));
    }
    return total;
}

def fall(i: int, pull: Pull, planets: tensor[f32, _, 4], points: tensor[f32, _, 4]) {
    at = points.vector(i, 0, 4);
    points.store(i, 0, at + pulled(at, planets, pull));
}
```

`table.vector(row, first, N)` reads `N` columns of a row, and
`out.store(i, first, v)` writes them. A vector, array or struct holds at most
64 numbers, and an index into one is a constant or an `int` proven to be
inside it. Vectors have their arithmetic, comparisons, `select`, reductions,
`min`, `max`, `clamp`, `abs`, `sqrt`, rounding, `sin`, `cos`, `exp`, `log` and
the methods that move lanes. `math.floor` and `math.ceil` give an `int`, so
their value needs a proven range too.

The ports say where a kernel's tables come from, by the names of its
parameters and in any order. **A number that has no port is a uniform of its
own name:** the frame supplies `strength` for `strength`, and `pull.strength`
for the field of a struct `pull`. Give `Port("crop", "uniform", key="near_crop")`
to read another value of the frame, or a `constant` port to fix the number in
the shader. The stages of a pass share up to 31 uniforms, and one that no
instruction reads takes no room.

The plan itself supplies four uniforms to a draw. `pixel_width` and `pixel_height` are one pixel as a
share of the target's width and height, and `point_width` and `point_height` are one point. They stay
right when the plan [follows its window](#following-the-window), so take a picture's proportions from
them (`pixel_width / max(f32(0.000001), pixel_height)`) and never from a number in the kernel. A
frame that gives one of these names a value is refused.

The CPU, Vulkan and WebGPU give the same result for a kernel or refuse it.
What cannot be proven safe on a GPU is refused:

| Rule | What to write |
|---|---|
| A loop's range has constant bounds and takes at most 65,536 steps. | `for k in range(8)` |
| An `int` stays within 32 bits. | Count with a loop variable, or carry a running total as f32. |
| `int(x)` of an f32 needs a proven range. | `int(min(f32(7), max(f32(0), x)))` |
| `//` and `%` take a nonnegative int and a positive constant. | `i // 6` |
| A column a kernel writes is a constant. | `out[i, 2] = value` |
| A row read with a computed index is proven nonnegative. | `table[max(0, k - 1), 0]` |
| A kernel writes only its own row. | `out[i] = value` |
| A local is bound on every path before it is read. | Bind it before the `if`. |

A pass refuses a computed row past the end of its storage. When a kernel does
arithmetic on its index, the pass also limits how many rows it can run over,
so that every int fits and every `f32(i)` is exact.

In a fragment kernel, write colors, and read `fwidth` ports and virtual
textures, outside every branch and loop. To sample in a loop, write both
components of a `coordinates` output and read the texture in the same block.
Such a sample reads mip level zero. To choose another, set `level` on the texture port to the
name of a scalar `coordinates` output and write it in the same block. `math.log` finds the level from
how many texels a pixel covers.

The portable format starts with `jac.kernel.2` on its own line, then
`rows N`, the most rows the kernel can run over. Each subsequent line is one
instruction, numbered from zero. The leading `param NAME WIDTH` instructions
have unique names. A vector or struct parameter is one `param` for each of its
numbers, named `pull.strength` for a field and `v.0` for a lane. Width zero denotes
an f32 scalar and widths 1 through 4 denote that many f32 lanes per row.
Operands are the numbers of earlier instructions in the same block or one
around it.

| Instruction | Meaning |
|---|---|
| `read PARAM LANE`, `write PARAM LANE VALUE` | One lane of the kernel's own row. Parameters count from one, lanes from zero. |
| `fetch PARAM LANE A B C ROW` | One lane of a computed row. For the index `i`, the row is at most `(A * i + B) // C`. |
| `literal`, `int`, `bool`, `index` | A constant, or the kernel's index. |
| `+`, `min`, `sqrt`, `floor`, `i+`, `imin`, `<`, `i<`, `and`, `f32`, `i32` | Arithmetic, comparisons and conversions. The `i` forms take ints. |
| `select C A B` | `A` where `C` holds, otherwise `B`. |
| `var KIND`, `set VAR VALUE`, `get VAR` | A local that a branch or a loop changes. |
| `if C`, `else`, `loop START STOP STEP`, `break`, `continue`, `end` | Blocks. A `loop` is also its counter's value. |

The engine rejects unknown revisions, duplicate names, invalid references and
incompatible bindings before emitting either shader format.

`FramePlan.upload` accepts complete rows in a flat `list[f32]` at storage
slots 0 through 3. The renderer copies these four-byte elements into its own
storage. Pass a second list as `more` to append its rows without joining the
two first. A later upload to that slot must preserve the row count and width.
A pass checks the shader's row width and accessed range against the allocation.
A CPU or CUDA tensor pointer is not a graphics buffer handle. Copy device
data to the host and supply the packed values to the renderer.

Define scene setup against `jacgame.render.FramePlan` and pass it the program's
`FrameGraph`, which draws with Vulkan on a desktop and with WebGPU in a page.

To draw into separate layers of one texture, name each layer.
`plan.target(["Left", "Right"], 4, ["rgba8"], 512, 512, depth=True)`
allocates one color array at slot 4 and independent depth attachments.
Draw to `target="Left"` and `target="Right"`, then sample slot 4
using a texture port with a scalar layer selector. Layer numbers follow
the order of the names, starting at zero. Finish every layer before
sampling. Array targets use one pass per layer and cannot use history.
Keep the layer count within the device’s array texture limit on every
target platform.

To read the last frame in a shader, give a render target a separate
range of texture slots. For example,
`plan.target("Trail", 4, ["rgba16f"], width, height, previous=5)`
lets the Trail pass sample slot 5 and later passes sample its new output
at slot 4. Both backends swap images on the GPU after each submission.
Each color attachment uses one slot in each range. Previous colors start
at zero. Call `frame(values, reset_history=True)` on a camera cut or a
replay restart to clear previous colors before drawing the next frame.

All WebGPU resources use bind group zero. Use the same buffer contents and
parameter keys across backends. The generated vertex stage converts the
vertical clip coordinate so the same scene stays upright on both devices.

| Binding | WebGPU resource |
|---|---|
| 0–259 | Textures. A virtual texture uses a 2D array and the following slot for the page table. |
| 260–519 | The sampler of texture binding minus 260. |
| 520 | A 128-byte uniform buffer. Word zero is the unsigned row count. The uniforms follow in the order the pass's stages name them, each a word that holds a 32-bit float. |
| 521 and up | Storage buffers of tightly packed rows. A compute stage can write a buffer and a later vertex stage can read it directly. |

For a PNG or JPEG texture, import `decode` from `jacgame.image`.
Call `picture = decode(source, budget=67108864)` on the file bytes in
the native game or web build step, then `gpu.texture(4, picture)` on
either frame plan. The budget covers the decoded RGBA8 payload, here
64 MiB, and defaults to 256 MiB. Allow extra working memory for decoding.
The decoder preserves row order and returns straight alpha. Convert
color assets to sRGB before importing. Use `srgb=False` on the texture
for linear data such as material masks. For generated pixels, construct
`Image(width, height, rgba)` from the same module. Use `picture.png()`
to encode an sRGB preview.

To sample several equal-sized images through one binding, pass a list
of images to `gpu.texture`. Set `layer` on the texture port to the name
of a scalar fragment input, or of a scalar `coordinates` output when the kernel computes it. Supply a
whole number, the same across each triangle for an input.
Both renderers generate mip levels separately for each layer.

The graph can name 256 textures. Each fragment or compute stage can sample up to
16 distinct textures, counting a virtual texture as two. Reading the
same image at several offsets or distinct coordinates costs one binding.
A `fraction` port requires all reads from that slot to use the same
coordinates and displacement. Vulkan uses descriptor
set zero for storage buffers. Set one holds just that pass’s sampled
images, in first-use order starting at zero. Studio displays the graph
IDs on both backends.

When instance data spans multiple rows, use `stride` to set the distance
between successive instances. For example,
`Port("end", "instance", 0, first=1, stride=2)` reads the second endpoint
of each line from rows 1, 3, 5 and so on. The default stride is one row.

Bind a fixed scalar such as `reach: f32` with
`Port("reach", "constant", values=[f32(0.6)])`. The value becomes part
of the shader and consumes no uniform word. For a tensor constant,
supply one value per component. Use a uniform for values that change
between frames.

For a dependent texture read, give the Jac fragment or compute kernel a
`tensor[f32, _, 2]` output such as `projected`. Bind that parameter with
`Port("projected", "coordinates")` and bind the image with
`Port("reflection", "texture", 20, uv="projected")`. Write both components
of `projected[i]` once, in one block, before the first read of
`reflection[i]` there. They can depend on any earlier sample. These coordinates stay inside the shader.

To sample a volume, render equal-height slices from top to bottom in
a 2D color target with `linear=True`. Bind the image with
`Port("volume", "texture", 20, uv="xyz", slices=64)` and supply
`xyz` as a three-component input or a `coordinates` output. Write all
three components before the first sample. The normalized depth runs from
the first slice center at 0 to the last at 1. Samples blend adjacent
slices and clamp within each slice, including at the top and bottom
edges. The target height must be divisible by the slice count. Both
fragment and compute stages sample level zero.

A compute pass can read a finished render target and write a storage
buffer for a later draw. Bind a two-dimensional texture and write its
normalized coordinates in the kernel. Compute uses level zero for regular
samples. Fragment sampling uses screen derivatives to choose a mip level.
Array layer inputs and virtual page selection require a fragment stage.
Keep draws to each target together. A dispatch ends the current render
pass, so render into another target after the dispatch. Finish with a
draw to the display.

For repeated geometry, pass `instances=n` to `draw`. A vertex port with
role `instance` reads one row per copy. A `storage` port reads one row
per vertex. Both can share an allocation with the same row width and
different `first` offsets. Direct draws may use indices.
In Studio, select a draw to inspect the instance count and its bindings.

A kernel can also read a row it computes. Give the port `rows`, the number
of rows it may reach, and bound the index in the kernel:
`row = int(min(max(value, f32(0)), f32(8388607)))`. The shader clamps it to the
last of the port's rows, on both targets.

To let a compute pass decide how much a draw covers, take
`row = gpu.amount(vertices)`, bind that row to the pass with
`Port("amount", "amount", first=row)` and give the pass to `draw` as
`amount=`. The kernel writes the number of instances. Read it back on the
frame graph with `gpu.drawn(name)`, by the name of the draw. Reading back
every frame can stall playback.

### Placing objects

`jacgame.objects.Objects` holds what the deferred renderer draws. A *shape*
is a mesh stored once. An *object* draws a shape at a place, and any number
of objects may draw the same one.

```jac
import from jacgame.mesh { Mesh, Material }
import from jacgame.objects { Objects, Coat, placement }

def quarry(count: int) -> Objects {
    rock = Mesh();
    rock.ball(0.0, 0.0, 0.0, 0.5, Material(0.4, 0.38, 0.35));
    objects = Objects();
    objects.shape("rock", rock);
    for k in range(count) {
        objects.add(
            f"rock {k}",
            "rock",
            placement((float(k), 0.5, 0.0), (15.0 * k, 0.0, 0.0), (1.0, 1.0, 1.0)),
        );
    }
    objects.paint("rock 0", Coat(0.8, 0.3, 0.1));
    return objects;
}
```

| Of an `Objects` | Does |
|---|---|
| `shape(name, mesh, travel=0.0)` | Stores a mesh. `travel` is how far a compute pass may move its vertices |
| `add(key, shape, matrix, coat)` | Draws a shape. The matrix is three rows of four |
| `put(key, mesh, matrix, coat)` | Both at once, for a mesh one object draws |
| `move(key, matrix)`, `jump(key, matrix)` | Move an object, and move it with no motion blur or trail |
| `paint(key, coat)`, `show(key, shown)`, `wear(key, shape)` | Tint it, hide it, or draw another shape in its place |
| `remove(key)`, `drop(name)` | Stop drawing an object, and free a shape no object draws |
| `reserve(vertices, clusters, objects, candidates)` | Keeps room for what comes later |

Call `deferred(gpu, objects)` once, and `gpu.place(objects)` before each
frame. Only the rows that changed are uploaded. When `objects.outgrown` is
set, call `gpu.restart()` and declare the passes again with `deferred`. The window and the
device stay, and so do the compiled shaders. A `Game` does all of this.

Each frame, **Placed clusters** moves the bounds of every object's clusters
to where the object is. A cluster is up to 64 triangles. Each view then
tests the clusters, lists the ones it sees and draws them with one indirect
draw. A cluster drawn by one object is a *candidate*, and a scene has at most
2,097,152 of them.

### Culling hidden geometry

Set `occlusion=True` in `deferred` to test clusters against a
hierarchical depth buffer. **Frustum visibility** selects candidates
by distance, view and mesh detail. **Occluder depth** draws those candidates
at the current pose, with the current jitter.
**Depth 2x** through **Depth 128x** repeatedly take the farthest depth in
each 2 × 2 region. Odd edges retain the final row and column. An empty
pixel contributes the far plane.

**Camera visibility** tests the projected bounding sphere against four
neighboring cells at each of three scales. A cluster is rejected if the
cells cover its entire projected extent and even the farthest sample
lies in front of the nearest point on the sphere, allowing for depth
precision. Near-plane crossings, oversized bounds and uncertain coverage
stay visible. Give moving geometry bounds that include its full travel.
Shadow casters use independent views.

This option reserves texture slots 67–74 and adds nine passes. Compare
the clusters the two draws cover and the combined GPU times for depth, culling
and **Geometry** with the option off and on. For an open landscape the
extra draw can cost more than the work it removes.

### Measuring a frame

Run `neojac dev observatory` in Perihelion and open the local URL in a
WebGPU browser, or `neojac dev perihelion` for its window. For Studio, run
**observatory** and inspect the passes in **Assets**. In the transport,
pause, step one frame and try **Polar**. Open **Build** to see the adapter,
draw passes, candidate triangles, buffers and frame time. One measurement
covers each compute dispatch or group of draws to a single render target.
GPU times need a device with timestamp queries. A page's browser rounds them.

**Device allocations** totals the memory the frame graph has taken for
geometry, uniforms, culling scratch, transfers and textures, with every mip
level, array layer, depth attachment and history image. Passes of the same
width and height share one depth attachment. Each pass clears it, and its
contents expire at the end of that pass. To sample depth later, write it to
a color attachment. The driver, the window's images and shader code are
outside the total.

If only the frame interval is high, check the display's refresh rate and,
in a page, the browser's scheduling. **Pipeline setup** measures the time to
prepare shader modules and pipelines when the graph is built. Two passes can
share a pipeline if they use the same shaders and render state, even with
different targets or uniform values.

A page draws with the adapter's own limits. A texture, storage buffer or
dispatch beyond one raises a `RuntimeError` that names the limit, as Vulkan's
does on a desktop.

### A 2D canvas

Build **Hold the Light** with an installed compiler and a Vulkan device.
Keep the moving light inside the green bar for 60 consecutive ticks to
score a point. A miss clears your progress toward the next point.
Move the mouse to steer and press **Esc** to quit.

Start in an empty directory. Save the project name in `jac.toml`.

```toml
[project]
name = "light"
```

In `archwire.jac`, give the native app a single entry module.

<!-- example: not checked: an archwire is one file of a project, beside its jac.toml -->
```jac
graph layers {
    main;
}

graph spaces {
    space game: native { entry main; }
    app light { run game; }
}
```

Save the game as `main.jac`.

```jac
"""Follow the light for a full second to score."""
import time;
import from jacgame.canvas { Canvas }
import from jacgame.draw { Layer }
import from jacgame.play { Clock }
import from jacgame.render { FrameGraph }

with entry:__main__ {
    gpu = FrameGraph(640, 360, "Hold the Light");
    try {
        sky = Canvas(640, 360);
        layer = Layer(capacity=64);
        layer.install(gpu);
        clock = Clock();
        last = time.monotonic_ns();
        (x, speed, held, score) = (320, 2, 0, 0);
        while gpu.poll() and not gpu.key("Escape") {
            now = time.monotonic_ns();
            (mouse, _) = gpu.cursor();
            bar = max(64.0, min(576.0, mouse * 640.0));
            for tick in range(clock.advance(now - last)) {
                x += speed;
                if x <= 12 or x >= 628 {
                    speed = -speed;
                }
                held = held + 1 if abs(x - bar) <= 64.0 else 0;
                if held == 60 {
                    score += 1;
                    held = 0;
                    gpu.title(f"Hold the Light   /   Score {score}");
                }
            }
            last = now;
            sky.reset();
            sky.rect(0.0, 0.0, 640.0, 360.0, 0x10112aff);
            sky.rect(bar - 64.0, 160.0, 128.0, 40.0, 0x207d6fff);
            sky.circle(float(x), 180.0, 12.0, 0xffd761ff);
            sky.rect(20.0, 320.0, held * 10.0, 8.0, 0x59fce2ff);
            layer.submit(gpu, sky);
            gpu.frame({});
        }
    } finally {
        gpu.close();
    }
}
```

Run `neojac build light --program --release -o light` and start
`./light` (`light.exe` on Windows). The bar at the bottom fills as you
track the light. The window title shows your score. The clock converts
elapsed nanoseconds into 60 Hz simulation ticks. Frames can contain zero
or several ticks. Only the simulation updates the score.

Call `gpu.poll()` before reading input. `gpu.cursor()` returns both coordinates
from one pointer sample. The top left of the game image is `(0.0, 0.0)` and
the bottom right is `(1.0, 1.0)`. A pointer in the margins after a resize
can fall outside that range. Hold the Light clamps the paddle to the play area.

For a second game, open `examples/starcatch` and run `neojac dev starcatch`
for Vulkan or `neojac dev starlight` for WebGPU. Move the mouse to catch
the falling star. The first catch comes at tick 105. Each catch speeds
up the next drop until the star moves nine pixels per tick. A miss resets
the streak. Press **Esc** to close the desktop window.

To measure 2D rendering, build with
`neojac build starcatch --program --release -o starcatch` and run
`./starcatch --benchmark`. The paddle follows the star for one simulation
tick per frame. After 60 warmup frames the benchmark times 600 frames,
including the final GPU wait. It renders offscreen, so the result excludes
display refresh and presentation. Add `--hardware` to require a physical
GPU and a mean frame time of at most 1/60 second.

In a page you can also steer by touch. **Space** pauses or resumes
and **R** starts over. In JacGame Studio choose **starlight** and **Run**.
In the transport, pause and step to watch the paddle and falling star. Save
a capture to inspect the 640 × 360 frame. Run `neojac test` in the example directory to check
the first catch, miss and paddle limits.

The example uses `Canvas` from `jacgame.canvas` to build triangles in logical
pixels, starting at the top left. Positive Y goes down. Supply colors as
`0xRRGGBBAA`, with `ff` for full opacity. Use `rect`, `circle`, `line` and
`triangle` in drawing order. `save()` and `restore()` bracket a local
`translate(x, y)`, `scale(sx, sy)` or clockwise `rotate(radians)`.
`camera(x, y, zoom, radians)` replaces the transform and centers that world
point.

For a reusable outline, import `Path` from `jacgame.canvas`. Start at
`path = Path(x, y)`, append straight segments with `path.line_to(x, y)`
and cubic Bézier segments with `path.cubic_to(x1, y1, x2, y2, x, y)`.
The first two pairs are control points. The last pair is the endpoint.
The optional `tolerance` bounds the distance from the curve to its line
segments in local coordinates and defaults to 0.25. Use a smaller value
if the camera magnifies the path. `canvas.fill(path, color)` closes the
outline and triangulates it once, reusing the triangles until the path
changes. The outline can be concave and run in either direction. Use a
single contour with positive area and no crossings or doubled-back edges.

Use `clip(x, y, width, height)` to restrict later drawing to a rectangle
in the current coordinate system. The clip stays fixed on the screen
when the transform changes. Nested clips intersect, including those
set under rotation or reflection. A collapsed rectangle clips everything.
For a scrolling panel, call `save()`, clip to the panel, translate the
content, draw it and call `restore()` to recover both the transform and
the previous clip. `reset()` clears the geometry, clips and saved states
and restores the identity transform.

Install a `Layer` from `jacgame.draw` on the frame plan once. Its capacity
counts triangles. A rectangle or thick line uses two, a circle uses one
per segment. Clipping can split a triangle into several triangles. Allow
for the resulting geometry in the layer capacity. Call
`layer.submit(gpu, canvas)` before `gpu.frame({})` on
each native frame, even when the canvas is empty. It uploads the active
positions and colors and sets the draw count. The default layer uses
storage slots 0 and 1, alpha blending and the display target. For a second
layer use another name and `slot=2`. Draw to a named offscreen target with
`target="map"` after allocating that target on the plan.

To draw a sprite sheet, allocate the texture before installing the layer.
For example, `plan.atlas(4, width, height, srgb=False, nearest=True)`
and `plan.tile(4, 0, 0, width, height, rgba)` upload a pixel-art sheet
without filtering across cell edges. Use `Layer(texture=4)` to draw
from it. For a composited panel, use the texture slot of the offscreen
target drawn by an earlier layer instead.

Import `Sprite` from `jacgame.canvas`. A single `Sprite()` covers the
whole image. For an eight-frame walk cycle on a four-column, two-row
sheet, create `walk = Sprite(4, 2, frames=8, ticks=6)`. Call
`canvas.sprite(walk, x, y, 32.0, 48.0, tick)` with the simulation tick.
Cells start at zero and advance across rows from the top left. Choose a
subsequence with `first` and `frames`. Set `loop=False` to stop on the
last frame. `tint` multiplies RGBA. Primitives, labels and sprites share
the same transform, clip and draw order.

For a static layer on either backend, fill the canvas before installing
it. Use `Layer(capacity=len(canvas.points) // 6, texture=4)` for a
nonempty textured batch and `layer.install(plan, canvas)`. The initial
geometry must fill the layer. Both kinds of layer use two storage slots.

Use `pixel_font()` from `jacgame.font` for HUD labels in Latin letters, digits and
basic punctuation. `font.draw(canvas, "SCORE 100", 8.0, 8.0, 0xffffffff, 2.0)`
draws white letters at twice their original size. `font.measure(text, scale)`
returns the width of the widest line and the total height. Both operations
reject missing glyphs. To draw your own alphabet, give `BitmapFont` a mapping
from characters to columns and a row count. Each column is a bit mask with
the top pixel in bit zero. The default spacing adds one pixel between letters
and two between lines.

For a TrueType or OpenType font, make a `Typeface(data)` of the file's bytes. Give the layer a texture
index, and call `face.install(plan, 4)` for it once. On each frame draw with
`face.draw(canvas, "Score 100", 8.0, 8.0, 0xffffffff, 24.0)`, where 24 is the height of a line in
pixels, then call `face.submit(gpu, 4)` before the frame. `face.measure(text, size)` is the width and
height it takes. The [limits](games.md#text) are those of a game's text.

### Dynamic boxes and lines

Use a depth-enabled `FrameGraph` and install
`Primitives(triangles=384, lines=128)` from `jacgame.draw`. A box uses
12 triangles. A grid with 10 cells on either side of the origin uses 42
line segments. The two draws share storage slots 0 and 1. You can install
a canvas layer at slot 2 after them for a HUD.

Build a `Geometry` from `jacgame.geometry` and call `reset()` each frame.
`box(x, y, z, width, height, depth, color)` places its center at the given
point. `grid(half, step, color)` draws in the XZ plane and `line` takes
two XYZ endpoints and a color. The vertex shader clips each segment to
the camera view and draws a one-pixel strip as two triangles. This keeps
the width consistent across drivers, including when the grid extends
behind the camera. Colors use the same RGBA order as the canvas.
`pose(x, y, z, yaw, pitch)` sets the origin and axes for subsequent shapes.
Angles are in radians. Use `identity()` to return to world coordinates.

On the native player call `primitives.submit(gpu, geometry)`, submit any HUD,
then call `gpu.frame(camera.projection(gpu.width, gpu.height))`. Use
`Perspective` from `jacgame.camera`. The deferred renderer’s `Camera` adds
exposure, bloom and detail settings to this projection. At zero yaw and
pitch the camera looks along positive Z with positive Y up. Positive yaw
turns toward positive X.

For static geometry, call `primitives.install(plan, geometry)` with
exactly the number of triangles and segments the batch holds. This stores
the initial vertices in the plan so a grid need only be uploaded once.

### Instanced boxes and HUD rectangles

A game with many boxes can send one record per object. Install
`Boxes(capacity, slot=2)` and `Rectangles(capacity, slot=3)` from
`jacgame.draw` after a grid at slots 0 and 1. The boxes use depth testing.
Rectangles draw in points from the top left, with alpha blending. Each batch
stores a single template mesh after its instance records.

Pass a flat `list[f32]` to each batch’s `submit(gpu, data)`. Use these
rows in order, with color channels in the range 0 to 1.

| Batch | First four values | Next four | Last four |
| --- | --- | --- | --- |
| Boxes | Center X, Y, Z, space | Width, height, depth, zero | Red, green, blue, alpha |
| Rectangles | Left, top, width, height | Red, green, blue, alpha | — |

To put text in a rectangle batch, import `RectBatch` from
`jacgame.canvas`. Create `hud = RectBatch()` once, then call
`hud.data.clear()` before drawing each frame. Both
`hud.rect(x, y, width, height, color)` and
`font.draw(hud, text, x, y, color, scale)` append instances.
Submit `hud.data` to the `Rectangles` batch. Each vertical run in a
glyph takes one instance.

Use space 0 for world coordinates or 1 for camera coordinates. A weapon
in camera space follows the viewer as they turn. An empty list hides
the batch. In a browser, set the instance count with
`gpu.set_draw_count("Boxes", 36, count)` or
`gpu.set_draw_count("Rectangles", 6, count)`. For a nonempty batch,
call `gpu.patch(slot, 0, data)` with the same rows before drawing the frame.

### Following the window

A plan is drawn at the size it was made with, and the picture is fitted into the window. Call
`gpu.follow(dt)` once a frame, with the seconds since the last, to draw at the window's own size:

```jac
import from jacgame.render { FrameGraph }

def play(gpu: FrameGraph, dt: float, values: dict[str, float]) {
    gpu.follow(dt);
    gpu.frame(values);
}
```

It resizes the picture once the window has stood still for 0.15 seconds, and returns whether it did.
Buffers and pipelines are kept, so a simulation goes on where it was. `gpu.share` is how many pixels a
point has, at most the `density` given (2.0): lay an overlay out in `gpu.width / gpu.share` by
`gpu.height / gpu.share` points, which is what the rows of `Rectangles` are in.

`gpu.resize(width, height)` sets a size of your own the same way. Both are for a plan that draws to
its display alone. One with targets of its own, as `deferred` has, is made again: `gpu.wanted(dt)`
gives the size to make it at, or `None`, for `gpu.restart(width, height)` and the passes again. A
`Game` does all of this itself.

### Connecting a native viewport

Install a Vulkan 1.1 driver with graphics and compute support. On macOS,
install the [Vulkan SDK](https://vulkan.lunarg.com/sdk/home#mac) with
the Vulkan loader and MoltenVK. Launch the game and Studio from an
environment where the loader can find the MoltenVK driver. This also
applies to offscreen captures. In a page the same program draws with WebGPU.

`jacgame.studio.Inspector(width, height, title)` opens a window, or takes the page's canvas. Its
`gpu` field is the frame graph. Give `Inspector.poll` the elapsed seconds,
a callback returning a scene snapshot and a callback handling an operation
and its argument. Call it on the window thread, once per frame after
`gpu.poll()`. Leave the loop if either returns false. Close the inspector
and the graph when the loop ends.

While Studio is connected, `Inspector.stats()` reports the latest 120
frame intervals in milliseconds. Its `gpu` entry reports the latest 120
observed GPU durations. Each series includes `samples`, `history`,
`frameIds`, `p50`, `p95`, `p99` and `max`. Percentiles use nearest rank.
Pair each duration with its frame ID when combining snapshots. A gap
in the IDs means a frame is missing from the sample. Two consecutive
frames can have the same duration.

For native measurements outside Studio, `gpu.timed_frame()` returns the
most recently measured submission number and GPU milliseconds for
uploads and passes. Submission numbers start at one. The result stays
`(0, -1.0)` until a timestamp result is available. Reading it never waits
for the GPU. The result can lag the submitted frame and excludes window
presentation. Call `gpu.finish()` to wait for the last submission at the
end of a run.

The native window uses FIFO presentation by default. For a benchmark, pass
`vsync=False` to `FrameGraph` to request immediate presentation. This can
tear. If the surface lacks immediate mode, window creation reports the
missing capability. Offscreen rendering has no presentation queue.

Use `gpu.set_fullscreen(True)` for a standalone window and
`gpu.set_fullscreen(False)` to return to its previous position and size.
`gpu.lock_pointer(True)` captures the mouse for continuous aiming.
Release it with `gpu.lock_pointer(False)`. Both calls return whether the
request succeeded. A docked native window cannot switch to fullscreen.
A page grants either only while it handles a key or a click, so ask on a press.
Read `gpu.fullscreen()` and `gpu.pointer_locked()` for the current state.
The browser can release either when the player presses Escape.

For input, import `ActionMap` from `jacgame.play` and bind keys by the codes a
browser gives them, standard gamepad buttons and stick axes. For example,
`actions = ActionMap({"Space": "jump"}, {0: "jump"}, {0: ("left", "right")})`.
Call `gpu.controls(actions)` once after polling. Use `actions.pressed("jump")`
for a new press and `actions.axis("left", "right")` for signed travel.
A stick's travel beyond `dead_zone` (default 0.18) scales to full range.

`gpu.gamepad()` reads the first mapped controller in the focused window,
or returns `None`. Pass the joystick index to `gamepad(index)` or
`controls(actions, index)` to address a particular device. The snapshot
contains a bit mask of standard browser button indices, left and right
stick x/y pairs in `axes`, and `left_trigger` and `right_trigger` in [0, 1].
See `examples/greywake/beacon.jac` for flight bindings.

A Studio launch connects the game over the app's local window channel. The desktop
can embed the surface on X11 and Win32. A browser uses a separate native window
on the machine running the game, and Studio shows its picture while you direct it. Vulkan draws directly into the game surface.
The viewer asks for serializable state and sends commands through the channel.
Keep snapshots compact. Use `gpu.pipeline(task, file, behavior)` to expose a pass and its
reflected bindings. The inspector adds frame and pass statistics. The device
allocation count covers memory allocated by the graph, including transfer
buffers. Driver and swapchain allocations are outside that count.
**Build** counts draw passes in the frame graph, bound
storage buffers and candidate triangles across all passes. The triangle
count includes every detail level and shadow caster before GPU culling.
It does not measure the triangles that reach the rasterizer.

**Pipeline setup** sums the time spent generating shader code and
preparing pipelines. **Shader modules** counts distinct
programs. Compatible passes can reuse one pipeline across different
resolutions. Each pass keeps its own resources and GPU time. Read these
counts with `gpu.preparation()` after building the graph.

For a native take, submit the desired view with `gpu.frame(values, present=False)`
and return `Inspector.image()` as the snapshot's `capture` field. This reads
a PNG from the GPU without swapping the live display. Include the recorded
inputs only on request. For comparison, replay them in an independent game
state and render its camera at the requested tick.

See `examples/perihelion/README.md` for the native controls
and shader interface. For a lit mesh, see `jacgame.deferred` in Greywake's
`beacon.jac` and `impl/beacon.coast.impl.jac`. Supply positions, normals and
linear base colors with `Mesh.vertex`, then connect indices with `Mesh.triangle`.
Draw one mesh with `deferred(gpu, single(mesh))`, with `single` from `jacgame.objects`,
or [place many objects](#placing-objects). Pass `camera.parameters(gpu, sun)` to
`gpu.frame` each frame. A camera at zero yaw looks along positive Z, with
positive Y up. Angles are in radians. Geometry outside the sun's orthographic
volume receives direct light without shadows.

To paint a mesh, put same-sized sRGB `Image` objects in `mesh.images`.
Supply one `(u, v, layer)` triple per vertex in the flat `mesh.mapping`
list of `f32` values. UVs start at the top left and repeat. All three
corners of a triangle must select the same zero-based layer. Use -1 for
plain vertex colors. The renderer multiplies the linear base color by
the sampled RGB and treats the surface as opaque. Reflected sunlight
uses the same material. `mesh.extend` rebases layers and shares repeated
references to the same image. To layer a repeating detail texture over a
mesh, fill its flat `charts` list with one `(u, v, coverage)` triple per
vertex and pass the `jacgame.streaming.PageGrid` of a virtual texture at
slot 10 to `deferred` as `surface_pages=`. A coverage of zero leaves a
vertex plain, and so does a mesh with no charts. The detail map multiplies
the surface color according to coverage and texture alpha.

Use `texture = gpu.virtual_texture(10, grid, root_tile, srgb=False)` to
allocate the physical pages and their address table. The root tile covers
the entire surface. Each RGBA8 tile includes a one-texel gutter on every
side. To follow a camera, create a `jacgame.streaming.Clipmap` with the
texture, a function that returns a tile for `(level, x, y)`, a radius and
an upload budget. Call `clipmap.update(u, v)` each frame with the camera
position in texture coordinates. Use `settle=True` for a still image or
a seek to load every missing page before drawing.

The **Atmosphere** pass computes a daylight sky in linear HDR. The
lighting pass samples the same sky for distant haze and reflections.
A smooth nonmetal surface reflects more sky at grazing angles. This
Fresnel response depends on the view direction and the surface normal.
The sun direction determines which part of the sky is bright.
`Sun.aerosol_depth` controls the vertical optical depth of airborne
particles from 0 to 2. The default is 0.035. Increase it to spread
more light around the sun. `Sun.haze` mixes surfaces with sky color as
distance increases. The sky uses single scattering for a ground-level observer.
The light color and power remain art controls. For a metallic mirror
test, start with low roughness, zero bloom and no local fog.

For a sky from a photograph, read an HDR or EXR file with `panorama(data)` from `jacgame.image` and
pass it as `deferred(gpu, objects, sky=...)`. It surrounds the scene, lights it and shows in
reflections, in place of the computed sky. `turn` in radians and `strength` are arguments of
`panorama`. In a `Level`, a `Sky` component does this.

Lamps belong to the scene's objects. For example,
`objects.light("porch", Lamp(0.0, 2.0, 3.0, 6.0, 8.0, 3.0, 1.0))` with `Lamp` from
`jacgame.objects` places a warm light at (0, 2, 3) with six world units of reach. The last
three values are linear red, green and blue intensities. Light falls off
with the square of distance and fades to zero at the boundary. Set
`radius` to limit intensity close to the source. Call `light` again with the same key to move or
change the lamp and `dim` to remove it, then `gpu.place(objects)`. A scene holds up to 256 lamps.
Set `outer` for a spotlight. It is the angle in radians between `aim`, the direction the light
points, and the edge of its beam. The light starts to fade at `inner`.

The renderer divides the view into 3,456 cells and lists the lamps that reach each one, so a pixel
is only lit by the lamps near it. Both backends include lamps in direct shading, bounced light, bloom, fog and transparent surfaces. Select **Lamps** in Studio to inspect their pass and
**Lamps in each cell** for the pass that sorts them.

A lamp with `shadow=True` casts shadows in every direction while it is among the lamps that matter
most to the camera, by reach over distance. `deferred` draws shadows for four lamps at a time.
Change the number with `lamp_shadows`, up to 42, and the size of each square face with
`lamp_shadow_size`, 256 pixels unless said. Each shadowed lamp costs one visibility pass and six
depth passes, which are kept from frame to frame until the lamp or a caster near it changes. Check
their GPU time and texture memory in **Build**. Casters within the first 0.1% of
the light’s reach along a face axis are clipped. The maps store raw face
depth. To avoid self-shadowing, surfaces offset the lookup along their
normal according to slope and texel size. Mist uses the cell diagonal
to smooth the transition across a shadow boundary. In Studio select
**Lamp shadow 1 visibility** to inspect culling and **Lamp shadow 1 +X** to
inspect the map looking along the positive X axis.

A `Stamp` paints a surface onto whatever lies inside its box: a poster, a scorch mark, a road line.
`objects.stamp("scorch", Stamp(surface, matrix))` projects the surface's color, finish, normal map and
glow down the box's own Y axis. The box runs from -1 to 1 on each axis before `matrix`
places it. `opacity` fades it, and `objects.lift` removes it. A decal marks solid surfaces that face
its projection, before they are lit.

An `Emitter` from `jacgame.particles` starts particles: smoke, sparks, rain. Give it a place with
`objects.emit("fire", emitter, matrix)`. Particles start at the matrix's origin, or in a ball of
`radius` around it, and leave along its Y axis within `spread` radians. `pull` adds to their speed each
second and `drag` takes from it. A particle goes from `size` and `color` to `size * grow` and `tail`
over its `life`. With `glow` above zero it adds light, which suits fire and sparks. Without, it is lit by
the sun and the lamps and covers what is behind it by `alpha`, which suits smoke and dust. A `surface`
gives it an image. With `columns` and `lines` the image is a sheet of frames played over its life. With
`bounce` of zero or more, a particle stops at or bounces off the solid surfaces in the picture.

Call `objects.drift(dt)` once a frame to let time pass, then `gpu.place(objects)`. The device moves the
particles in **Particles moved**, which runs only in a frame that time passes in. An emitter with a `burst` and
a `rate` of zero ends by itself. `objects.quench` ends any emitter at once. The first emitter of a scene, and one
that needs more room than there is, plans the passes again and drops the particles in the air. To avoid that
during play, call `objects.reserve(0, 0, 0, 0, particles=4096, emitters=16)` first.

A `Surface` with `blended=True` is drawn as glass, after the solid scene is lit. Its `alpha` says how
much of its own color covers what lies behind. Highlights and reflections of the sky stay
bright on clear glass. Transparent surfaces need no sorting: overlapping layers are weighted by their
distance from the camera, so the order of two layers close together is approximate. They cast no
shadows. A surface with `cutoff` above zero drops the texels whose alpha is below it, in the picture
and in every shadow map.

The renderer retains visibility results and directional and local shadow
maps while their inputs stay unchanged. It compares the uniform values
each pass actually receives. A change to a culling parameter also
refreshes each map that uses its draw list. Moving, hiding, adding or removing an object
reruns culling and refreshes the maps. Painting one does not. If a simulation writes to the positions buffer, the renderer
redraws the faces every frame. Hover over **Reused passes** in **Build**
for the names or select a pass in **Assets** to see **Last frame**.
A reused pass has no new GPU timestamp.

For temporal reconstruction, create one `Temporal()` from `jacgame.deferred`
per view. Pass it as the third argument to `camera.parameters` once per
submitted frame. Each call advances the subpixel sample and stores the
camera pose and lens. Reset it on a cut or a seek.

```jac
import from jacgame.render { FrameGraph }
import from jacgame.camera { Sun }
import from jacgame.deferred { Camera, Temporal }

def draw(gpu: FrameGraph, camera: Camera, sun: Sun, history: Temporal, cut: bool) {
    if cut {
        history.reset();
    }
    values = camera.parameters(gpu, sun, history);
    gpu.frame(values, reset_history=cut);
}
```

With `deferred(gpu, mesh, render_scale=0.75)`, geometry and direct light
use 75 percent of the display width and height. The scale is fixed when
building the plan and defaults to 1.0. **Previous positions** runs before
position modifiers. **Geometry** projects the current and previous vertices
into their respective views. Slot 8 carries motion in UV units, previous
view depth and shadow visibility. **Resolve** reads previous HDR
color and depth in slot 19 and reconstructs slot 85 at display resolution.
It checks visibility against nearby depths and clips old colors to the
current neighborhood. Calling `camera.parameters` without a history gives
a single unjittered view.

**Sun shadows** covers the light volume. **Near shadows** follows the
camera at four times the linear texel density. The center moves in whole
light texels. Each pass culls its own casters, including objects off camera.
The surface shader blends the two filtered results near the edge of the
inner map. Set `Sun.radius` to cover the scene and `shadow_size` in
`deferred` for the width and height of **each** map. Each stores an
`r16f` distance and a depth attachment. For custom passes, allocate
`span = gpu.index(vertex_count, mesh.indices)` once per mesh and use
`indices=span` on all draws in that frame plan.

For a higher density near the viewer, pass `shadow_page=1024` to
`deferred`. This replaces the inner map with a moving window over a
16 × 16 grid, equivalent to 16,384 texels along each axis. Nine pages
stay resident. Each has a one-texel border for filtering. The fine
region spans one eighth of the sun volume's width. In **Assets**, inspect
**Page 1 visibility** and **Shadow page 1**. These numbers identify
physical layers. Moving the window by one cell replaces one row or
column. Unchanged pages can be reused when the light, casters, detail
and visibility inputs are stable. Moving the sun or animating the shared
positions invalidates the maps.

Each page needs a visibility dispatch and a depth draw, adding 16 passes
over the single inner map. Budget for the extra work in **Build**.
The parameter is the interior size of a page, from 16 to 4096 texels.
Use zero for the single inner map.

Set `contact_length` in `deferred` to the length of a short ray toward the
sun in world units. Zero disables contact shadows. **Contact shadows**
checks six projected points against the visible surface positions, fading
at the screen boundary and toward the end of the ray. It writes a single
`r16f` mask in slot 23 at the surface resolution. **Lighting** uses the
darker of this result and the directional shadow maps for direct sunlight.
Use a short distance for fine details. Offscreen and hidden blockers are
absent from this pass and long rays can miss thin objects.

To light mist between the camera and the scene, import `Fog` from
`jacgame.deferred` and pass `fog=Fog(distance=105.0, density=0.0038,
scale_height=5.5)` to `deferred`. The distance caps integration along each
view ray in world units. Density is extinction per world unit up to
`base_y` (zero by default). Above that height, density falls by a factor
of e for every `scale_height` units. `albedo` sets the fraction scattered
from 0 to 1. Positive `anisotropy` concentrates light toward the sun.
Use 0 for isotropic scattering. The accepted range is −0.95 to 0.95.
`Sun.haze` still mixes distant surfaces with the sky. Reduce it when
adding mist or set it to zero to examine the volume alone.

In **Assets**, inspect **Fog scattering** for sunlight filtered by the
wide shadow map, light from the sky and the probes, and the lamps
that reach each cell. A shadowed lamp’s six depth
maps say how much of a cell receives its light. Lamps add light
without changing extinction. The camera grid has 64 depth slices spaced
more closely near the eye. The volume models single scattering. **Fog integration 4**, **16** and **64** combine scattered light
and opacity front to back. **Volumetric fog** samples the result at the
visible surface or the end of the volume for the sky, before bloom and
tone mapping. Thin shafts can be smaller than a grid cell.

Budget five passes and texture slots 75–79. At 1280 × 720, the four
80 × 45 × 64 grids and the full-size result use about 14.1 MiB together.
Cells span 16 surface pixels per axis, coarsened as needed to keep the
slice stack at most 8192 rows tall.

**Surface** stores linear base color and metallic weight in a half-float
attachment. This keeps dark colors through the lighting pass, including
emissive materials with color values below one 8-bit step. Budget 32 bytes
per surface pixel for the four color attachments, plus depth.

Light from the sky and from other surfaces needs no setting to begin with. **Sky light** sums the sky
once a frame, so shade takes the color of the sky at that hour and goes dark at night. For light that
bounces, and for rooms that are dark because no sky reaches them, pass probes:

<!-- example: not checked: these lines are in a game that has its `gpu` and `objects` -->
```jac
import from jacgame.probes { Probes }

deferred(gpu, objects, probes=Probes(spacing=1.5))
```

Probes lie in three nested grids of 16 × 8 × 16 around the camera. `spacing` is the distance in world
units between those of the finest grid, and each grid is three times as wide as the one before, so 1.5
reaches 12, 36 and 108 units to each side. Pick a spacing a little under the size of a room's features.
A wall thinner than a tenth of the spacing may let some light through. Levels use 1.5.

Each frame an eighth of the probes send 64 rays each into the scene's triangles. **Probe rays** finds
what each ray meets, **Probe hits** lights it with the sun or one of the lamps, with what the surface
gives off and with the light the probes already hold, and **Probe shadows** traces back to that light.
**Probe sight** keeps how far each probe sees in 64 directions, by which a surface leaves out the
probes behind a wall. **Probe light** blends the result into the grid. A change of light shows at once
and settles over about two seconds. **Light around** gathers the probes at half resolution for solid
surfaces. Glass, smoke and mist read them directly.

Objects take part with their coarsest level of detail and the average color of their textures. Skinned
meshes, blended glass and foliage that is mostly holes receive bounced light but do not send any. The
probes, their rays and the trees over the triangles use about 9 MB of buffers for a small scene. At
1280 × 720 a scene of 5,000 moving spheres took 1.5 ms more on an Apple M5 Ultra.

For reflections of visible objects, set `reflection_length` on `deferred`
to a positive distance in world units. Zero leaves sky reflections alone.
**Screen reflections** projects the reflected ray into the current view.
It checks twelve positions along the ray and refines the first crossing
five times. Hits replace the reflection
of the sky and the probes with light from the surface. Misses retain it. Thin objects may fall between samples.
Hidden objects, offscreen geometry and reflections of reflections are
outside the scope of this pass.

Slot 66 holds the signed reflection adjustment and receiver depth in
`rgba16f` at the surface resolution. At 1280 × 720 this costs about 7 MiB.
**Resolve** filters the adjustment across nearby depths according
to material roughness before temporal reconstruction. Use a smooth metallic
plane with bloom off to check placement. Increase roughness to soften the
reflected edge. Screen reflections fade out by roughness 0.52.

The deferred renderer filters linear HDR light at half, quarter, eighth
and sixteenth resolution. `Camera.bloom` is the fraction of light spread
by this filter before tone mapping. The default is 0.06. Set it to zero
to inspect a material without light from adjacent pixels. The four
intermediate targets occupy slots 13 through 16. Inspect their dimensions
and texture offsets in **Assets**.

To animate vertices before drawing, pass a list of `(name, count, shader)`
tuples as `modifiers`. State how far a vertex can move from the stored mesh
as the shape's `travel`. A bound that is too small can clip the motion or its
shadow at the edge of the image. Every object that draws the shape shows
the same animation.

`shape.first()` is the row of the shape's first vertex. Bind `POINTS`,
`NORMALS` and `COLORS` of `jacgame.objects` from that row to change its
positions, normals and colors. If a modifier writes position coordinates,
the renderer keeps the previous ones for motion vectors. For a modifier's own data, `first = objects.attach(rows)` stores
rows of three numbers, which the kernel reads from `ATTRIBUTES` at `first`.
In Greywake, **Next hoop** colors the hoop of the next gate this way.

#### Cooking and loading meshes

Call `jacgame.assets.partition(mesh)` on an individual opaque part to
group nearby triangles into clusters. It reorders the indices in place.
Each cluster has at most 64 vertices and 64 triangles. Vertex order,
normals and materials stay intact, so a deformation kernel can keep
using the same vertex IDs. Partition each level before adding it to the
scene. Keep the original ordering for surfaces
where triangle order matters, including intentional depth ties.

`mesh.layout()` returns the number of indices in each cluster. Without
partitioning, the renderer groups consecutive triangles in clusters of up
to 64. The camera and sun each test the bounds of every cluster.

Use `jacgame.assets.cook(path, meshes)` to write a ZIP of named meshes from
a dictionary. Names accept letters A–Z and a–z, digits, dashes and underscores.
Each independently compressed entry stores little-endian float32 position,
normal and material data, losslessly delta-coded 32-bit indices and
one byte per cluster recording its triangle count. The pack accepts
up to 2³⁰ vertices per mesh. Cooking sorts names,
uses fixed timestamps and replaces the previous pack only after a successful
write. Build packs on a little-endian machine and load them on little-endian
targets. The ZIP directory includes each entry’s mesh header. Rebuild
older packs before opening them. `pack.shapes[name]` gives the vertex and
index counts without decoding a mesh. The loader checks the header again
when it reads the entry.

Open a `MeshPack(path, budget=67108864)` in a loading phase. Call
`pack.load(name)` for a shared mesh. Loading a new entry reads it
synchronously and evicts the least recently used entries until it fits.
The budget charges the larger of the inflated entry and the decoded
payload, including the 40-byte header, 32 bytes per adaptive detail range,
48 bytes per static vertex or 80 per skinned vertex, four bytes per index
and one byte per cluster. Skinned meshes add four unsigned 32-bit joint IDs
and four normalized float32 weights to each vertex. A textured mesh adds
12 bytes per vertex and four bytes per image pixel across all layers.
It excludes decoder scratch space, runtime containers, caller references
and GPU allocations. A single entry larger than the budget is rejected.
Use `pack.release(name)` to drop a cached reference and `pack.close()` in
a `finally` block to empty the cache. To assemble
a scene without changing the cached meshes, start with an empty `Mesh`
and call `mesh.extend(part)` for each part. This rebases the triangle indices.

For the Assets panel, add `jacgame.studio.mesh_item(name, mesh, source_file,
"Cooked", pack.compressed[name])` to the snapshot items before combining
parts. Give each item a unique name. The panel reports the vertex and
triangle counts, index, vertex and decoded image cost, compressed payload,
and the first twelve distinct vertex materials converted to sRGB for
display. They describe the mesh before any animation or shader writes.
For painted meshes, **Base color maps** shows the total decoded RGBA
cost and an opaque sRGB preview of each layer used by those materials.
Match the layer number to the **Base color** row beside a material.
Layers are local to this asset. Studio counts a shared image once across
its detail levels. Prepare each mesh item at load time and reuse it in
subsequent snapshots.

#### Selecting detail on the GPU

Use `partition(mesh, max_error=1.5)` on a static mesh to build adaptive
geometry. The limit is in world units. The simplifier groups nearby
clusters, keeps patch borders fixed and estimates the error of progressively
simpler triangle sets using positions, normals, UVs and material data. Levels
reuse the same vertices. All their indices occupy memory. Use the default
`max_error=0.0` to build clusters at the original detail only.

Both shadow views and the camera choose detail independently for each
patch using the same lens, distance to the patch bound and output height.
`Camera.detail_pixels` defaults to one pixel. Reduce it for finer detail.
The estimate describes the source geometry. Use a fixed topology for
surfaces that deform independently of that shape. An object with a range of
distances keeps its internal patch selection.

Rebuild cooked meshes for the NJMS version 7 layout. **Assets** reports
stored triangles and the counts at the two extremes of patch selection.
The number actually visible also depends on the view and culling.

For an object with several meshes, provide them in
order of increasing camera distance. Start at zero. For example,
`objects.levels("Grove", pivot, [(0.0, trees), (48.0, silhouettes)])`
adds both and returns their keys, `Grove:0` and `Grove:1`.
The camera and sun passes select the same level by squared
camera distance. Exactly at 48 metres the second level takes over.
The two views still test each cluster against their own frustums.

Both meshes are resident. Budget for their **combined** vertex and
index buffers. For inspection, pass `trees` to `mesh_item` with
`alternatives=[(48.0, silhouettes)]`. Assets lists the triangle count
at each distance. Expand a shared color to find other items that use it.

For a part that can disappear, call `objects.show(key, False)`. Every view
leaves it out, and its room stays taken. `objects.remove(key)` gives the
room back.

#### Combining distant objects

Use `jacgame.world.Hierarchy` when several objects can share a distant
representation. Give each one a distinct name. Register the bounds
of each fine one with `tree.leaf(name, center, radius)`, then group
two or more roots with `tree.combine(name, children, error)`. Add an
object for each group with its simplified geometry. You can
group those again to form a larger district.

Choose a positive geometric error in world units that includes the error
of every child. Call `plan = tree.plan()` after grouping. The walker
records each group before its children so a view can hide a whole branch
in one pass. Each frame, use `hidden = plan.hidden(camera, gpu.height, pixels)`.
The hierarchy
estimates error in pixels from vertical field of view, frame height and
distance to the nearest point of the group's bounding sphere. A smaller
pixel budget retains finer geometry. Call
`objects.show(name, name not in hidden)` for each name to apply the selection to every view. Children and parents never draw
together. These grouped meshes stay in memory.

When combining the result with a `Landscape`, show or hide both
`land.key(name)` and, once resident, `land.key(name, True)`. Pass `minimum=land.reach` to `plan.hidden` and enclose
each streaming pivot in its leaf sphere so the combined mesh never takes
over while a fine page can be active.

#### Streaming a landscape

Use `jacgame.assets.MeshStream(path, limit)` for background reads. Its
worker owns the archive. `limit` uses the same byte accounting as `MeshPack`, including
completed jobs until collection. `request(name)` queues a mesh once and
returns false if the queue budget is full. Pass `max_jobs` to cap the
number of outstanding reads. Lowering the cap preserves queued work and
blocks new requests until enough results are collected. The landscape
uses `land.batch` for this cap during interactive frames, with a default
of four reads. `collect(name)` returns
`None` while the read is pending. Use `load(name)` for synchronous
startup loads and call `close()` on exit to join the worker.

For a deferred scene, create a `jacgame.world.Landscape` with the stream,
switch distance, prefetch distance beyond the switch and a unique prefix.
For example, `Landscape(stream, 48.0, 3.0, "Forest")` sizes the pool at
reservation. It projects each mesh's 51-metre prefetch radius onto the
horizontal plane, rounds out to grid cells and counts overlapping page
requests. This conservatively covers every camera position. The pool stays
fixed during play. To impose a hard budget, pass `pages=(vertex_pages,
clusters)`. If the budget fills, farther meshes keep their proxies.
Each vertex page holds 64 vertices, and `stream.pack.clusters[name]` is the
number of clusters of a mesh.
For an inspection item with only the proxy loaded, pass
`streamed=(vertex_count, index_count, cluster_count, switch_distance)`
to `mesh_item` with the fine mesh’s counts from `stream.pack.shapes` and
`stream.pack.clusters`. Studio shows triangle and cluster counts at each distance.

1. For each fine mesh in the pack, call
   `land.proxy(objects, name, center, distant_mesh)`.
2. Call `land.reserve(objects)` before `deferred`.
3. Before each frame, call `land.update(objects, camera)` and then
   `gpu.place(objects)`. For a still image, use `settle=True`
   on the update. Close the landscape in a `finally` block.

A spatial grid finds nearby meshes. The nearest meshes that fit receive
pages first. Both views keep drawing the distant mesh until the fine
mesh is available. The GPU then selects detail by distance. When the
camera moves away the pages become available for reuse. Send
`land.stats()` as `pages` in the inspection state to show the pool in
**Build**. The pool size covers vertex attributes, triangles and bounds.
**Device allocations** also includes render targets, staging memory and
other resources.

For a draw that changes size, allocate enough storage for its largest
frame and use that capacity in `draw`. Call `gpu.set_draw_count("sparks", n)`
to draw the first `n` vertices of the named direct pass. For a direct
indexed draw, `n` counts indices from the start of the pass's index range.
For example, `gpu.set_draw_count("quads", 6)` draws one indexed quad
using four shared vertices. A draw with an `amount` takes its count from the GPU.
The count
stays in effect until changed. Zero skips the draw and still clears its
target. Set both counts with `gpu.set_draw_count("sparks", 6, instances=n)`
to draw `n` copies of six vertices each. Omitting the instance count
restores the declared instance capacity. For `topology="lines"`, each
pair of vertices draws one independent, one-pixel line. Line counts must
be even and triangle counts must be multiples of three vertices. Vulkan and
WebGPU both check the count against the original capacity.

For custom rendering, `gpu.patch(binding, first_row, values)` queues
complete rows.
Transfers run before the next frame's
passes. `gpu.uploads()` returns bytes and GPU milliseconds for the last
completed frame. A negative time means no measurement is available.

#### Hosting a native race

Beacon Sound in `examples/greywake/README.md` shows how to
run two clients against one headless server. A client is the game's program
in a window or in a page, and both can be in one race. The example has no
accounts, so run it among people you trust.

`jacgame.channel` carries messages over WebSocket. Use `Listener()` for a
loopback server on an available port. Read `listener.port` and call
`listener.accept()` each update until a channel arrives. Pages may join only
from the origins you name, `Listener(port, address, origins=["https://play.example"])`,
since a browser lets any page dial. The client calls
`connect("ws://127.0.0.1:49070")` at startup, or `wss://` for a server behind
TLS. A page can connect but cannot listen.
After connection, `Channel.send(payload)` and `Channel.poll()` are
nonblocking. Poll in every update to flush pending sends and read a list
of complete byte messages. Each message carries 1 to 65,536 bytes. A send queue over
256 KiB closes the connection. Check `closed` for a clean disconnect,
handle connection errors and close channels and listeners on exit.

Record predicted controls in a `jacgame.play.Tape`. Create a
`Prediction(tape)` and pass each contiguous block of server inputs to
`commit(first, frames)`. Restore the matching authoritative state, seek
to `prediction.confirmed` and simulate the remaining recorded inputs
again. For remote movement, push increasing server ticks and equal-width
numeric vectors into `Snapshots`. Sample a few ticks behind to interpolate.
Studio shows the `network` clocks and peers in the Play details. Advertise the
`leave` command to enable **Leave race**. On leave, close the channel
and trim the recording to confirmed inputs before enabling Replay.

#### Simulating rigid bodies

Import `World` and `Shape` from `jacgame.dynamics`. The same simulation runs on
the desktop, on a server and in the page, with the same results. Each world owns
a Jolt physics system. Call it from one thread. Set `workers` to run solver jobs in parallel.
Use metres, seconds, kilograms and radians. The default gravity points down
along Y. Contact slop defaults to 0.002 metres.

```jac
import from jacgame.animation { Transform }
import from jacgame.dynamics { Shape, World }

with entry {
    scene = World();
    scene.add(Shape.box((4.0, 0.25, 4.0)), Transform(y=-0.25));
    ball = scene.add(Shape.sphere(0.5), Transform(y=2.0), mass=2.0);
    scene.impulse(ball, (2.0, 0.0, 0.0));
    scene.tick(1.0 / 60, steps=2);
    print(scene.state(ball).pose.y);
    scene.close();
}
```

A shape is built once and may be shared by any number of bodies:

| Shape | Is |
|---|---|
| `Shape.box(half_extents)` | A box |
| `Shape.sphere(radius)` | A ball |
| `Shape.capsule(radius, half_height)` | A cylinder along Y with round ends beyond its half height |
| `Shape.cylinder(radius, half_height)` | A cylinder along Y |
| `Shape.hull(points)` | The convex hull of points, given as one flat list of x, y and z |
| `Shape.mesh(points, corners)` | Triangles, three indices each. For bodies that never move |
| `Shape.heights(samples, width, depth)` | A square grid of heights, row after row along x, centred on the body. For bodies that never move |
| `Shape.group(parts)` | Shapes each at a `Transform`, colliding as one body |

`shape.faces()` gives a shape's triangles, nine numbers each, to draw or to
measure. Positive mass creates a dynamic body. Set
`continuous=True` on fast projectiles to sweep through the tick. Zero mass
creates a fixed collider. For moving platforms use `kinematic=True` with
zero mass and call `move(key, pose, dt)` before each tick. Set linear and
angular velocity together with `velocity(key, linear, spin)`. Apply a force
for one tick or an instantaneous impulse. The optional third argument to
`force` and `impulse` is a world point. Omit it to act at the centre of mass. `torque` turns a body for one tick, and
`place(key, pose)` puts it somewhere else at once.

`damping=(linear, angular)` slows a body over time and `gravity` scales the
world's pull on it. `slides` and `turns` name the axes a dynamic body may move
along and turn about: `slides="xy", turns="z"` keeps it in a plane. A body with
`sleeps=False` is simulated even when it is still.

Run one `tick(dt)` per fixed clock step. Use `state(key)` to read the pose,
velocity, spin and awake flag. For display between two ticks, sample
`previous.blend(current, fraction)` with a fraction from 0 to 1. This
interpolates rotation spherically and position, velocity and spin linearly.
The awake flag comes from the nearer tick, choosing the later tick at
the midpoint. Keep simulation on its fixed clock. Draw a rigid mesh with
`objects.move(name, pose.matrix())`. Attach `state(key).inspect()` as the item’s
`motion` field to show the state in Studio. `remove(key)` retires that key for the rest of
the world's lifetime. Size `capacity` for the peak concurrent body count.

Each body has a 15-bit group and mask. A pair collides when each mask
includes a group bit from the other body. `ray(origin, delta, mask, ignore)`
casts the segment from origin to origin + delta. Its mask selects groups
directly. Optionally ignore one body by key. The result is the nearest hit
with its body key, travel fraction, world position and surface normal, or
`None`. `sweep(shape, pose, delta, mask, ignore)` moves a whole shape along
that segment and answers the same way. `touching(shape, pose, mask)` lists the
bodies a shape overlaps.

A body added with `watch=True` reports its contacts. Read them with
`contacts()` after a tick: each `Contact` has the two bodies' keys, whether it
`began` or ended, and for one that began its position, its normal away from the
body with the lower key and the speed the two came together at.
`contact.other(key)` is the body that is not `key`. `sensor=True` makes a body
that reports what enters it and stops nothing, for a goal or a trigger. Contacts
come in the same order on every run.

`save()` gives the whole state of the world as bytes: bodies, joints, contacts,
characters and vehicles. `restore(state)` puts it back, and the simulation goes
on from there exactly as it did the first time. That is how a replay seeks and
how a networked game takes back a guess. The world must hold the same bodies and
joints as when it was saved. Restore only states your own program saved.

Joints hold a dynamic body to a place in the world, or to a second body with
`other=another_key`. Points and axes are in world space, and the bodies stand as
they should when the joint is made.

| Joint | Leaves free |
|---|---|
| `weld(key)` | Nothing |
| `pin(key, point)` | Turning about the point |
| `hinge(key, point, axis, low, high)` | Turning about the axis, from `low` to `high` radians |
| `slider(key, axis, low, high)` | Sliding along the axis, from `low` to `high` metres |
| `socket(key, point, axis, swing, low, high)` | Swinging the axis within a cone and twisting about it, as a shoulder does |
| `distance(key, point, target, maximum)` | Anything within a distance |

`drive(joint, speed=…)` runs a hinge or slider as a motor, `drive(joint, to=…)`
takes it to a place and `drive(joint, rotation=…)` turns a socket. `strength`
limits the force, and `drive(joint)` lets go. `reading(joint)` is where a hinge
or slider is. Two bodies a joint holds pass through each other unless
`collide=True`.

For a tether, call
`joint = scene.distance(key, point, target, maximum)`. The attachment points
start in world space. By default the second point stays fixed. Set
`other=another_key` to attach it to a second body. Use equal `minimum` and
`maximum` for a fixed length or supply `frequency` in Hz and a `damping`
ratio for a spring. Remove a joint with `detach(joint)`. Removing either
body releases its joints.

Call `scene.buoyancy(key, surface, normal, dt)` before each tick to apply
an impulse based on the submerged volume below a local water plane.
Supply a point on the surface, an upward normal and the tick interval.
Set `ratio` to fluid density divided by body density, `linear` and
`angular` for drag and `fluid_velocity` for the current. The method
returns whether the solver applied a fluid impulse.

#### Moving characters, vehicles and ragdolls

`jacgame.movers` moves things that are more than a rigid body.

A `Character` stands, climbs steps, slides along walls and rides what moves
under it:

```jac
import from jacgame.animation { Transform }
import from jacgame.dynamics { Shape, World }
import from jacgame.movers { Character }

with entry {
    scene = World();
    scene.add(Shape.box((10.0, 0.5, 10.0)), Transform(y=-0.5));
    hero = Character(scene, Shape.capsule(0.3, 0.6), (0.0, 0.92, 0.0));
    for tick in range(60) {
        foot = hero.walk((2.0, 0.0, 0.0), 1.0 / 60);
        scene.tick(1.0 / 60);
    }
    print(foot.ground, round(foot.position[0], 1));
    scene.close();
}
```

`walk(wish, dt, leap)` takes the velocity the character wants along the ground
and an upward speed to jump with, applies gravity, and answers a `Footing`:
position, velocity, the ground's normal, the body it stands on, and `ground`,
which is `"ground"`, `"steep"` or `"air"`. Set `step` to the highest stair it
climbs and `slope` to the steepest hill. `reshape(shape)` crouches and stands up
again, and is `False` where there is no room.

A `Vehicle(world, body, wheels)` puts wheels on a dynamic body whose front faces
+z. Each `Wheel` has its place on the body, its suspension's shortest and longest
length, `steer` for how far it turns and `axle` for the driven axle it is on.
Call `drive(gas, turn, brake, hand)` before each tick, a positive turn towards
+x, and draw the wheels where `wheels()` says.

A `Ragdoll(world, rig, bones, pose)` gives the joints of a `Skeleton` bodies.
Each `Bone` names its joint and has a length, a radius and a mass, and the bones
are listed from the hips outwards. `follow(pose)` bends it towards a pose with
motors, `limp()` lets it fall, and `pose(base)` reads it back as the place of its
first bone and a pose to blend or draw.

#### Moving a mesh along a route

`jacgame.navigation` finds the route: see [Finding a way](games.md#finding-a-way). For a boat or a
vehicle, make the `NavMesh` from the surface it moves on, with the radius of its footprint.

To draw the object, call `objects.move(name, pose.matrix())` each frame
before `gpu.place(objects)`. A `Transform` is a translation and an
(x, y, z, w) quaternion.
`parent.compose(child)` places a child relative to its parent. Use
`blend` to interpolate poses. Greywake moves the rival this way.

#### Skeletal animation

For a mesh with moving parts, create a `jacgame.animation.Skeleton`.
Each joint has a name, a parent index and a local bind transform.
Use -1 for a root. Parents come first. Give `Mesh.bind` a list in vertex
order with one to four (joint index, weight) pairs per vertex. The weights
are normalized when bound and travel with the mesh through cooking.
Use a fixed mesh topology.

#### Importing models

A game reads glTF 2.0: a `.glb`, or a `.gltf` with its buffers and images
beside it. `jacgame.assets.import_gltf` gives a still `Mesh` of a scene.
`import_figure` gives a `Figure`: the mesh, its `rig` and its `clips`.
For a file with sidecars, pass a second argument mapping each URI to its bytes.
Choose a zero-based `scene`, or get the default one.

```jac
import from jacgame.assets { import_figure }
import from jacgame.objects { Objects }

def walk(objects: Objects, seconds: float) {
    with open("pilot.glb", "rb") as source {
        pilot = import_figure(source.read());
    }
    clip = pilot.clips["Walk"];
    pose = pilot.rig.sample(clip, seconds);
    objects.bend("Pilot", pilot.rig.palette(pose), clip.shape(seconds));
}
```

Every node of the scene is a joint of the rig, so a clip that moves nodes
plays as one that moves a skin does, and several skins share one rig. Moves,
turns, scales and morph weights keep their linear, stepped or cubic keys. A
vertex follows its strongest four joints. A material keeps its base color,
normal, roughness and metal, occlusion and glow maps, its cutoff and its
transparency. Images are PNG, JPEG or KTX2. Draco compression is refused.
The `budget` argument, 256 MiB by default, limits the decoded numbers and
images. Cooking the mesh keeps its images, weights and morph targets. Keep
the rig and clips with the game.

A model of another tool is turned into a `.glb` once, while the game is made.
`jacgame.exchange.to_glb(path)` reads FBX and OBJ files itself. It opens a
`.blend` with the Blender installed on the machine, or the one the `BLENDER`
environment variable names. The result holds its images. `missing` names
those that were not found beside the model.

```jac
import from jacgame.exchange { to_glb }

def bring(path: str, out: str) {
    made = to_glb(path);
    for name in made.missing {
        print(f"no image {name}");
    }
    with open(out, "wb") as f {
        f.write(made.glb);
    }
}
```

For example, a hinge one unit above a base can swing a two-part mesh.

```jac
import from jacgame.animation { Skeleton, Transform, Track, Clip }

def swing(seconds: float, strength: float) {
    rig = Skeleton([("Base", -1, Transform()), ("Hinge", 0, Transform(0.0, 1.0, 0.0))]);
    turn = Track(
        [0.0, 1.0],
        [Transform().rotation, Transform.euler(0.0, 0.0, 0.0, 0.7).rotation],
        "rotation",
    );
    clip = Clip(1.0, rotations={"Hinge": turn});
    pose = rig.sample(clip, seconds, repeat=False);
    palette = rig.palette(rig.blend(rig.rest, pose, strength));
}
```

`Clip` accepts translation, rotation and scale tracks by joint name, and
morph weight tracks by the target's name. A missing
channel uses the local rest transform. Sample at the simulation time in seconds.
Clips loop by default. Blend in local space with a strength from zero to
one. Pass a world transform as the second argument to `rig.palette` to
place the entire object.

Add the shape with `objects.shape("arm", part, travel)` and an object of it
with `objects.add("Arm", "arm", matrix)`, then call `objects.bend("Arm", palette, morphs)` on each frame that changes the
pose. `morphs` maps the names in `part.morphs` to weights. `travel` bounds how
far a vertex goes from its rest position. It is twice the mesh's radius
unless given. One compute pass, **Figures**, bends every posed object before
the camera and shadow passes, and keeps the previous positions for motion
vectors. Objects with the same mesh each keep a pose of their own. In Greywake,
**Windward** is a hull and two sails bent this way.

To expose a pose in Studio, set the inspected item's `rig` field to the
result of `jacgame.studio.joint_state(rig, pose, name, time, duration)`.
Use the same blended local pose and clip time as the displayed frame.
The inspector shows the clip playhead in seconds, each joint’s parent,
local XYZ position and axis-angle rotation in degrees. A single-axis
rotation shows a signed angle. Other rotations show a unit axis followed
by the angle.

#### Scrubbing a native sequence

Create a `jacgame.animation.Track` with strictly increasing times and a list
of equally sized vectors. For instance, `Track([0.0, 60.0], [[1.0], [0.0]],
"linear").sample(15.0)` returns `[0.75]`. The default `cubic` mode uses
neighboring keys and their timestamps to interpolate smoothly. Use `step`
for cuts and `rotation` for shortest-arc interpolation of four-component
quaternions. Use `rotation_step` to hold a rotation until the next key.
For authored splines, give a cubic or rotation track `tangents`, one pair
of incoming and outgoing derivatives per key in units per second.
Sampling outside the interval holds the nearest endpoint.

Use **Sequence** for animation and **Playtest** for input replay. Advertise
`time` and `play` in the inspection commands. Return `length` and `time`
in ticks, and one entry per track with `name`, item `id`, `start` and `end`.
A `time` command seeks the animation. A `play` command with value `Sequence`
starts it. Keep a separate clock and preserve the game camera while
scrubbing. When comparing a take, restore both the recorded simulation
`tick` and the animation `time`. Greywake’s native dolly shows this pattern.

#### Playing spatial audio

Import `Mixer` and `Sound` from `jacgame.audio`. Before opening the device,
load mono samples in the range −1 to 1 with `mix.clip(samples, rate)` or use
`mix.load(data)` for the bytes of a WAV, FLAC, MP3 or Ogg Vorbis file. Channels
are averaged to mono. For a standalone program, `embed` from `jaclang.comptime` puts the file in the build.

```jac
import from jacgame.render { FrameGraph }
import from jacgame.camera { Sun }
import from jacgame.deferred { Camera }
import from jacgame.audio { Mixer, Sound }

def play(gpu: FrameGraph, camera: Camera, sun: Sun, data: bytes) {
    mix = Mixer(voices=8);
    try {
        bell = mix.load(data);
        if mix.listen() {
            source = Sound(4.0, 2.0, 6.0, radius=3.0, gain=0.4, room=0.25);
            mix.play(0, bell, source);
            while gpu.poll() {
                mix.x = camera.x;
                mix.y = camera.y;
                mix.z = camera.z;
                mix.yaw = camera.yaw;
                mix.place(0, source);
                gpu.frame(camera.parameters(gpu, sun));
            }
        }
    } finally {
        mix.close();
    }
}
```

The default sample rate is 48 kHz. Only one mixer may open the device.
`listen()` returns false if it cannot open it. Submit controls from one
thread. Each voice has a zero-based slot. Use `repeat=True` for a loop.
`place` keeps the playhead. Gain falls with inverse distance outside the
radius. Set `occlusion` from 0 to 1 to attenuate and filter the source,
`room` from 0 to 1 for reflections and `pitch` from 1/16 to 16 to change
playback speed. Call `stop(slot)` for one voice or `reset()` at a timeline
cut to clear all voices and reflections together.

For offline review, leave the device closed. `mix.render(frames)` advances
the same mixer and returns interleaved left and right f32 samples. Render
regularly as you submit commands. The 4,096-event queue raises an error if full.

### Authoring a scene

Keep what people place in a data file and what it does in Jac. A `.scene` file lists
entities in order. Each has an ID that never changes, a name, a parent, a place
(`at` in metres, `turn` as yaw, pitch and roll in degrees, `size` as a scale) and
its components. This is `lane.scene`:

```toml
format = 1

[[entity]]
id = "lane"
name = "Practice lane"

[[entity]]
id = "lamp"
name = "Harbor lamp"
parent = "lane"
at = [0.0, 3.0, 0.0]

[entity.Lamp]
power = 2.0
sway = 0.5
```

A component is a node that extends `Component`. Its fields are what the file holds and
what Studio shows, with each field's `sem` as its help. A field is a number, a
Boolean, a string, a triple, a list of numbers, an `EntityRef`, or the name of an asset: a `MeshRef`, `MaterialRef`, `ImageRef`,
`PanoramaRef`, `SoundRef`, `MovesRef` or `SceneRef`. Studio offers the names there are. For a triple that is a
color, name it in `schema[Lamp](["glow"])`, and Studio shows a swatch.
`Inspect` asks a component to check itself and `Step` advances it by one tick:

```jac
import from jacgame.scene { Component, Inspect, schema }
import from jacgame.scenefile { open_scene }
import from jacgame.layout { Layout }
import from jacgame.behavior { Run, Step }
import from jacgame.editor { Editor }

node Lamp(Component) {
    has power: float = 1.0,
        sway: float = 0.0;

    can verify with Inspect entry {
        if self.power < 0.0 {
            visitor.flag("Lamp.power", "cannot be negative");
        }
    }

    can swing with Step entry {
        lean = visitor.recall("lean", 0.0) + self.sway;
        visitor.keep("lean", lean);
        visitor.pose(visitor.entity.at, (0.0, 0.0, lean));
    }
}

sem Lamp.power = "Light output in watts.";

with entry {
    scene = open_scene("lane.scene", [schema[Lamp]()]);
    layout = Layout(scene);
    run = Run(scene, layout);
    run.step();
    layout.update();
    print(layout.matrix("lamp")[1]);
    editor = Editor(scene, "lane.scene");
    editor.command(
        "edit",
        {
            "label": "Raise the lamp",
            "items": [
                {"op": "set", "entity": "lamp", "field": "at", "value": [0, 4, 0]},
            ],
        },
    );
    run.step();
    layout.update();
    print(layout.matrix("lamp")[7], scene.unsaved(), scene.undo());
}
```

- Every change is an operation in `scene.edit`, or a Studio command through `Editor`.
  Each has an exact inverse, so undoing a removal gives back the same file. An edit
  made on an earlier revision starts a branch and keeps the one it leaves.
- `Layout` composes the placements into a flat array and refreshes only what an edit or
  the run moved. The frame loop reads that array and never walks the graph.
- `Run` keeps what play changes apart from the authored scene. After an edit, call
  `run.replay(frames, tick)` to see the same input against the new scene.
- A file with an unknown component or field, or a value of the wrong form, is refused
  with the entity and field named. `scene.problems()` lists what the components report.
- Saving writes the whole file in one fixed form, so a comment in a file edited by hand
  is lost at the first save. It writes the fields that differ from what the component declares, and a field
  left out has the declared value.

To draw the scene, give entities the `Model` component of `jacgame.cast`. Store each mesh a
`Model` may name with `objects.shape(name, mesh)` and make a `Cast(scene, layout, objects)`. Each
entity is then the object of its id. An entity with a `Light` is a lamp of its id, with `Particles` an
emitter and with a `Decal` a stamp. Give `Cast` a `jacgame.library.Library(folder)` for the materials
and models of an [assets folder](games.md#assets). `cast.stock()` gives the schemas of
[every component of the engine](games.md#what-an-entity-can-be). After each edit call `cast.sync()`, and call
`gpu.place(objects)` each frame. Add `cast.known` to the editor's checks to refuse an edit that
names a mesh the build does not have.

Beacon's `yard.jac` shows a scene in a game with its own frame loop. A `Level` does all of this for
a `Game`.

### Connecting a game

The app card runs ordinary apps too. A `jacgame.game.Game` is connected to Studio already. A game
with its own frame loop connects through `jacgame.studio.Inspector`, in a window and in a page
([Connecting a native viewport](#connecting-a-native-viewport)). See `examples/perihelion/main.jac`
and its implementation for a complete connection.

1. Give `Inspector.poll` a callback that returns a serializable snapshot. Include `name`, `world`,
   `target`, `rules`, `mode`, `items`, `selection`, `layer`, `layers`, `commands`, `tick`, `fps`,
   `time`, `recorded`, `length`, `tracks`, `events` and `stats`, which `Inspector.stats()` gives.
   Even a fixed view needs a camera. For example, return `"camera": {"mode": "Canvas"}` and
   `"cameras": ["Canvas"]`. Include position and orientation in the camera for 3D play.
   Each item needs a unique nonempty string `id`, strings for `name`, `region`,
   `kind`, `behavior` and `file`, a numeric `position` array, a `materials` array of
   names and an integer `triangles` count. Set `selection` to an item id. Use
   `gpu.pipeline(task, file, behavior)` for a pass. Keep asset paths
   relative to the project. Expose only data intended for inspection.
2. Handle the advertised operations in the second callback. Validate the arguments in the game.
   Capture a JPEG or PNG and the input log only on request. For comparison, render from the
   supplied take and restore the live state.
3. Pass a third, `nudge`, in a game whose scene can be [dragged](#studio-wire-contract).

If the program stops with an exception, Studio shows **Game error**, stops sending scene commands
and includes the message in what you send the agent and in `studio.failure`.

#### Studio wire contract

`jacgame.studio.Inspector` speaks this for a frame graph. For another host,
`jacgame.wire.Wire` carries the messages, from Studio's socket on a desktop and
from the page around a page's game, and `jacgame.studio.Viewport().read(wire.receive())`
decodes them. Keep one decoder per connection. What follows is what they say.

With `JAC_DEV_FRAMED=port:token`, a desktop game connects to
loopback, send the token and a newline, then announce a surface with a
newline-terminated JSON object such as
`{"does":"viewport","viewport":1,"window":1,"docked":false}`. The window
number is positive and unique within that connection. Studio addresses
the window with `heard: "viewport"` and a JSON string in `said`. Each
request line is at most 1 MiB, excluding the newline. Preserve a partial
line until the next read. The decoder ignores incompatible requests and
raises `ValueError` for oversized lines.

The inner request has `gameview: 1` and a string `op`. For native
`dock`, send the host, a Boolean `visible`, and `size` as integer pixel
coordinates and extents `[x,y,width,height]`. A separate window uses
`{"kind":"window","parent":0}`. Embedded `x11` and `win32` hosts use a
positive parent handle. Each extent is at most 65535 and must be
positive while visible. Placement works before inspection starts.

All other requests carry a nonempty string `channel` and a positive,
strictly increasing `request` within that channel. Start with `inspect`
to bind the channel. Use `read` to refresh state. Browsers exchange the
same objects directly with the parent window. Native games include
the reply under `gameview` in another surface announcement. Example
request and reply metadata follow. `have` is the `serial` of the last reply Studio took, or 0. A successful reply also includes
the scene in `state`. The inspector describes the device under
`state.stats.renderer`: `api`, `adapter`, `driver`, `software`, `bytes`
allocated, `upload` in bytes and `transfer` in milliseconds for the last
frame, `preparation`, the names of `reused` passes, and `passes` with each
one's `name` and `ms`, negative where the device gave no time. Its `software`
flag identifies a CPU renderer, which cannot demonstrate physical GPU coverage.
A game that draws without a frame graph omits `renderer`.

```json
{"gameview":1,"op":"inspect","channel":"session","request":1,"have":0}
{"gameview":1,"channel":"session","request":1,"serial":1}
```

Each reply advances `serial`. A browser game can publish a local change
with request zero. Counters and input samples must be integers that
JavaScript represents exactly. Studio ignores stale replies and replies
for requests it has yet to send.

A game with a scene file may answer with what changed in `state.scene` since the reply Studio
has, as `Inspector` does, so that an edit of a large scene costs what it changed:
`{"since": serial, "same": [...], "fresh": {...}, "rows": {...}}`. `same` names the fields that are
as they were and `fresh` holds the new values of others. `rows` has `entities` and `places`, each as
`{"gone": [ids], "put": [[id, row], ...]}`, where a row whose ID Studio has replaces it and
another goes after the row with that `id`, or first for `""`. `{"all": [...]}` replaces them all. A game that
no longer has that reply sends the whole scene.

Optional records may be absent or JSON `null`. For example, a static mesh
can omit `rig` or send `"rig":null`.

For a scene item with material colors, `finishes` can describe each
color in the same order. A flat finish needs only a `type`, such as
`{"type":"Flat shaded"}`. For a physically based finish, send finite
`roughness` and `metalness` values together to show both in Assets.

* `capture` takes no argument. Return a JPEG or PNG data URL in
  `state.capture`. When supporting `recording`, return `state.inputs`
  with one integer per recorded tick. A cinematic without player
  input can omit this track. Studio checks live captures and imported
  takes before retaining them.
* `recording` loads the input array. `compare` renders a saved camera at
  `value.time` and `value.tick`, using `value.inputs` when present.
  A tick may equal the log length. Return the rendered tick, image,
  triangle count and target in `state.matched` as `tick`, `capture`,
  `triangles` and `target`. A reply for another tick cannot replace
  the comparison. The game still validates its own camera, input
  encoding and scene constraints.

* `edit`, `undo`, `redo`, `revision`, `drop`, `save` and `saved` edit the
  scene in `state.scene`, which `jacgame.editor.Editor` writes. Pass each
  to `Editor.command`, advertise `SCENE_COMMANDS` and return
  `Editor.state()`. `edit` takes `{"label": ..., "items": [...]}` with the
  operations `set`, `add`, `remove`, `copy`, `move`, `attach` and `detach`. A `set` with
  an `axis` from 0 to 2 gives one number of a field of three and leaves the others. Its
  optional `on` names the revision to start from, `join` merges a drag into one
  revision and `why` is the reason Studio shows with it. A refused edit changes nothing and gives its reason in
  `state.scene.refused`. With an assets folder, `new` makes a material or a terrain image, `pack` and
  `unpack` turn an entity into a scene file and back, and `sculpt` is one touch of a terrain brush.
  `reshape` works on a whole terrain: a `mode` of `rain`, `settle`, `smooth` or a paint, a `strength`, and for
  a paint the slopes and heights it goes on, `steep` and `high`. `redraw` changes an image, named in
  `entity` as `image:<name>`, by `crop`, `size` or `format`, and `weave` makes one, `name`, of a channel of
  others: `red`, `green` and `blue` are each `{"image": ..., "channel": ...}`. An asset is edited as an entity,
  `material:<name>` with part `Material`, and so `effect:`, `fitting:`, `mix:` and `moves:`. An operation on
  what a placed scene holds changes the scene, or with `only` that copy alone. `reset` gives a field of a copy back
  to its scene. An operation that makes no sense is refused like any other.
  `save` adds `files` to the state until the next command, one for each file that changed: its `path`,
  with its new `text` and the text it replaces in `was`, or for an image its `data` in base 64, and the
  SHA-256 digests `mark` and `was`. Studio writes them and answers with `saved` and the revision number.
  Give `Editor` a `Layout` so `places` says where each entity stands, as a
  row-major 3 × 4 matrix, and give it `shells`, the outline points of each mesh by
  name, from `jacgame.layout.shell`. Studio picks and outlines objects with them. Each line
  of `history` lists the entities its step `touched`.

* `nudge` shows a drag while it lasts. Its value is `{"entity": id, "field": "at" | "turn" |
  "size", "value": [x, y, z]}`. Draw the entity there, and what it carries with it, without
  editing the scene, and answer `{"moved": [{"id": ..., "matrix": ...}]}` in place of a
  state, with the matrices in the form of `places`. Studio sends one after another while the
  pointer moves and a single `edit` when it is let go. `jacgame.game.Game` answers it. A game that does not advertise `nudge` gets each move as an `edit` that
  joins the one before.

* `models` takes no argument. Return `state.models`, one record for each asset the game
  can show: its `name`, its `kind`, a `mark` that changes when it does, and a `picture` as a PNG or JPEG
  data URL. A model's has its `triangles` too. A component field of the form `mesh` that names
  one shows it. `jacgame.portrait` makes the records, and a `Level` gives them all while `neojac dev` runs it.
  `state.sketched` is false while some have no picture yet: Studio asks again.

* `cue` takes an `entity` with a `Sequence` or `Shots`, `at`, the second to show it at, `rate`, how fast it
  goes on from there, and `through`, whether to see a film through its cameras. Or it takes nothing,
  which lets it go. Return where that is in `state.scene.cue`.

* `bench` shows one asset by itself, by its `kind` and `name`, or with no value goes back to the
  world. The other fields say how, and those left out stay as they are: `look`, `body`, `clip`, `at`,
  `playing`, `pace`, `values`, `channel` and the rest of `jacgame.bench.View`. `again` starts it from its
  beginning, and with `steps` it goes on that many frames of 1/60 second and holds, so two versions of it can be
  pictured at the same moment. `state.scene.bench` says what is shown and `state.scene.subject` what it is made of.

* `chart` colors terrains by `height`, `slope` or `paint`, or with an empty string draws them as they are.

* `mirror` takes the pixels Studio shows a native game at, `[width, height]`. The game draws at that size
  and sends its next new frame by itself, as `mirror` with a JPEG data URL and the `sight` it was drawn with.
  With no value it draws at its window's size again.

* `hud` takes whether the game's own text and panels are to show. Studio hides them in
  **Direct**, where its own controls are, and shows them in **Play** and when it closes.

* `view` takes the camera. Its value is `{"eye": ..., "glide": seconds}`, where `eye`
  has `x`, `y`, `z`, `yaw`, `pitch` and `fov`. Without `eye` the game gets its camera
  back. It gets no reply. Report the camera each frame was drawn with in `state.sight`: the
  same fields with `near` and `aspect`. `jacgame.camera.Viewfinder` does both.
  `Inspector.finder` holds one and handles `view`. Studio offers **Direct** only to a game that reports `sight` and has a
  scene.

#### What an agent sees of a game

An agent can use the viewer's `discover` and `observe` operations to read the available
controls and what the game says of itself: `studio.game` has its mode, goal, commands and
frame times, and `studio.scene` its entities, component fields, models and last steps. With Follow enabled, `studio.screen` opens a
section of the drawer, `studio.inspect` selects or frames an object, changes camera or
runs a scenario, and `studio.seek` positions the simulation or sequence. In a game with a
scene, `studio.look` flies to an entity, `studio.asset` opens an asset by itself, `studio.edit` sends one undoable step of
operations on the IDs and fields in `studio.scene` with a `label` and a `why` the
person reads as it happens,
`studio.history` undoes, redoes or shows a revision, and `studio.save` writes the file.
`studio.take` keeps the current frame, then compares it with the edited scene at the same
tick, so the person sees both images side by side. The raw image and input log stay
out of the observation.

## Project terminals

In **Code**, choose **Toggle terminal** next to the image button in the prompt, or
press **Ctrl + backtick**. The first time you open it, a shell starts in the
project directory. The panel slides up under the prompt and leaves the architecture
in view. Press the shortcut again to hide it and return to the prompt.

- **+** opens another shell. Each tab keeps its own working directory and history.
  **Hide terminal** leaves the shells running. The **×** on a tab ends that shell.
- Drag the divider or focus it and press the up and down arrows to change the height.
  **Maximize terminal** fills the conversation column. **Restore terminal** brings
  the prompt back.
- Select terminal text and choose **Add to prompt** to put it in the current draft.
  Check it for secrets before you send it. The terminal doesn't send its contents
  to the agent automatically.
- Under each command, the conversation shows the last lines it printed: up to six while it
  runs, three once it has ended. Unfold the command for all of it.
- Choose **View command output** on a command in the conversation to read the
  agent's output in a separate tab. Opening that tab never runs the command.

A terminal shows UTF-8 text. Where your environment sets none of `LC_ALL`, `LC_CTYPE` and
`LANG`, as in an app opened from the Dock or a menu, the shell starts with
`LC_CTYPE=C.UTF-8`. An app that you run from the App card gets the same.

Terminals belong to the open project. Switching conversations keeps the same
shells. Switching projects takes you to that project's shells. Ending the
project server ends its shells. The terminal is available in Desktop and on a
local project page served on loopback. A recording has no shell.

## The swarm

**Swarm** shows conversations side by side as tiles, over the picture and the one conversation
beside it. The pane that lists the sessions stays where it is. The address keeps it
(`stage=swarm`).

- **Each open session is a tile:** its whole conversation, with its own form, answers and
  buttons, as it is beside the picture. Every tile goes on by itself, so several agents are
  asked, answered and read at once.
- **The other tiles are new sessions that have not begun.** One is no session, and is listed
  nowhere, until something is asked in it; what is asked there begins a session in that tile,
  which the pane then lists with the others. There is always one to begin in.
- **The tiles fill the page,** up to four across and two down by the room there is, and scroll
  when the sessions are more.
- **A tile's head names its session,** and holds two buttons: one puts an idle session away, as
  its row in the pane does, and the other shows that conversation beside the code.
- **A click on a session in the pane goes to its tile,** opening the session again if it was put
  away.
- **Code shows the picture again,** with the conversation of the tile used last beside it. So do
  **Review** and a file an agent names in a tile: they are shown on the picture, with that tile's
  conversation.
- **The picture follows no agent while the swarm is shown.** It follows the session beside it
  again once the page shows the code.

## The repository

**Repo** opens on **Changes** alongside the conversation and terminal. Select **Files** to browse the project, even before you initialize Git. Select **Settings →
Open projects in → Repo** to make it your starting view. Use **Project** for storage,
**History** for past revisions and **Branches** for branches and stashes.

When the project has a GitHub remote, **Pull requests**, **Issues** and **Actions**
appear in Repo. Sign in to GitHub when prompted. If the repository has issues disabled,
Repo hides **Issues**. You can [connect a remote](#saving-and-sharing-a-repository)
from **Project**.

Changes refresh while you work. Select **All changes** to leave a file or module.
Review history and draft a message during a turn. Staging, committing, discarding and
stashing wait until the agent finishes. **Stash all** includes untracked files, even
outside a filtered view. Commit messages survive tab changes.

Everything it does to the repository is a command of [`neojac git`](git.md) run in the project,
and what the command said is shown when it is refused. It starts no `git` and no `gh` of the
machine's, and needs neither.

The head of the view says where the work is: the branch, and how far it is ahead of and behind
the branch it follows, with what closes the distance: **Fetch**, **Pull**, **Push**, and for
a branch that has gone apart from what it follows **Rebase onto** and **Merge**. A branch that
follows nothing is pushed to the remote and follows it there. A merge, a rebase, a cherry-pick or a
revert that stopped part way is said there, with **Go on** and **Abort**.

| Tab | Shows, and does |
|---|---|
| **Changes** | The files staged, changed, not tracked and in conflict, each with the lines it adds and takes away, and the change of the one chosen. A file, a module, a layer or all listed files can be staged and unstaged, a change is discarded, the changes are stashed. **Commit** makes a commit of what is staged with what you wrote (Ctrl or Cmd with Enter does too), and **Amend** changes the last one |
| **Files** | [Browse files](#browsing-files), preview images and Markdown, and read highlighted source alongside the conversation |
| **Project** | [Save or share a repository](#saving-and-sharing-a-repository), see the current branch and manage storage. With a GitHub remote, review pull requests, assigned issues and runs on this branch |
| **History** | The commits of every branch, or of this one, newest first, each with the branches and tags at it, narrowed by text in their messages. A commit chosen shows its message and what it changed, file by file |
| **Branches** | The branches, each with what it follows and how far apart they are: one is switched to, made (**New**), merged into this one, and deleted, one whose commits are nowhere else only by **Delete unmerged**. Below them the stashes (**Apply**, **Drop**), the work trees, the remote branches and the tags |
| **Pull requests** | The host's pull requests, filtered as the host filters them (`is:open author:@me`). One opened shows its conversation, its review threads, its checks and its files as patches. It is commented on, reviewed (a click on a line of a patch writes a comment there; **Approve**, **Request changes** or **Send as comments** sends them as one review), its threads answered and resolved, its branch updated, and it is made a draft or ready, merged, closed and opened again. **Check out** fetches its branch and goes to it. **Architecture** shows the changes since the common ancestor. If the revisions are missing locally, **Fetch for review** gets them without switching branches. **New** opens one for this branch |
| **Issues** | The host's issues, filtered the same way: one is read, commented on, closed and opened again, and a new one written |
| **Actions** | The workflow runs, of one workflow or of all, of this branch or of every one, and by status, followed as they go. A run shows its jobs and their steps, and a job its log, opened at what failed. A run is run again, whole or its failed jobs, or cancelled; a run of a contributor's branch that waits is approved, and a deployment that waits for review is approved or rejected. **Run workflow** starts one that can be started by hand, with its inputs, and a workflow is turned off and on |

### Review changes on the architecture

**Changes** shows the working tree on [the project diagram](#the-picture-and-the-code).
Choose a file to open its change. In **Changes**, choose a layer or module to narrow the
file list. Select **All changes** to restore the whole list. **Stage shown** and
**Unstage shown** affect only the files listed in that group. **Commit** includes everything
staged, including files outside the current selection.

Select a connection to inspect it. Expand the changed wires to see which names were added
or removed. Choose **Actual size** to scroll through the diagram and **Fit diagram**
to see the whole picture. **Open in Code** takes the selected revision and focus to the source view.

- In **History**, select a commit or use the slider to move through the listed commits.
  The diagram compares a commit with its first parent.
- In **Branches**, **Compare** shows both branches since their common ancestor and lists
  the modules changed on both sides.
- In a pull request, the same selection filters **Files** and review threads in
  **Conversation**. In an issue, expand **Link architecture** to insert a layer, module or
  wire into the comment draft. You can edit the comment before sending it.
- In **Actions**, the diagram uses the workflow file at the run's revision when available
  locally. Arrows show declared job dependencies. A job opens its log when its displayed
  name matches exactly one declaration and one run job. Matrix names can differ.

### Working with the repository

- **Work is handed to a session from where it is found.** **Hand to a session** on a pull
  request, **Address in a session** on a review thread, **Hand the failures to a session** on
  checks or a run that failed, and **Start a session on this issue** write what is to be asked,
  with the lines, the log or the issue it is about, into a session's form. Nothing is sent until
  you send it. **Ask a session to write it**, on a new pull request, hands the branch to a session
  that writes its title and body for you to read.
- **The view follows the repository.** What is changed here is read again every few seconds while
  the view is shown, and when the page is looked at again; a run that is going is followed until
  it ends.
- **A project without Git** opens directly on **Files**. Use **Make this a repository** at the
  foot of the sessions pane to enable version control.
- File browsing requires a driving client. A [watcher](#one-who-drives-and-those-who-watch)
  cannot request the project's file tree or arbitrary file contents through Repo.
- **The welcome and a recording have no Repo.**

### Browsing files

Choose **Repo → Files** or press **Ctrl+P** (**⌘P** on macOS) to find a file by name
or path. Type a few letters in order, use the arrow keys and press **Enter**.
In the tree, the left and right arrows collapse and expand folders. Drag the divider to
resize the tree. **Show ignored files** includes local build output and other ignored paths.

The viewer is read-only and follows changes on disk. Jac uses the same highlighting,
outline and navigation as **Code**. Other supported languages and configuration
formats, including TOML, YAML, JSON, Python, Rust, C, JavaScript and TypeScript,
load their highlighting from the app. Unknown formats open as plain text.

- **Find and copy**. Press **Ctrl+F** or **⌘F** to find text. Use **Enter** and
  **Shift+Enter** to move between matching lines. Use the toolbar to wrap lines or
  copy the file.
- **Ask about some code**. Select text or click a line number and Shift-click
  another to select a range. **Ask agent** adds a file and line reference to the
  current draft. **Explain** also writes a question. You can remove the reference
  or edit the question before you send it. Select **••• → Ask agent** for the whole
  file when no lines are selected. Right-click a folder to reference the folder.
- **Follow a Jac name**. Ctrl-click (⌘-click on macOS) or double-click a name in a
  working file. Its definition, declaration or implementation opens in **Files** at the
  matching line and column. Use the **Back** and **Forward** arrows above the file
  or **Alt+Left** and **Alt+Right** to retrace your steps. A definition in the
  runtime outside the project opens in **Code**.
- **Find references**. Click a Jac name, then choose **Find references** below the
  source or press **Shift+F12**. You can also right-click the name and choose
  **Find references**. The first search waits for the project index. Results include
  declarations and are grouped by file. Select a line and column to read that use.
  The list stays open as you move between files. Press **Escape** or click **×** to
  close it. Commit snapshots have no live language services.
- **Move between views**. Choose **••• → Show in architecture** for a Jac file with
  a place in the diagram. The folder button in **Code** reveals the file in **Files**.
  A file link in a conversation step opens the file at the line the step names.
- **Explore a revision**. Choose **••• → File history** or right-click a folder and
  choose **Folder history**. Select a commit, then **Browse files** for its tree or
  **Open file** on a diff for that version. A reference from a snapshot includes the
  commit. Choose **Working tree** to return. Browsing never checks out the commit.
- **Open the file manager**. In a desktop window, **Open folder** opens the project
  in your system file manager. Choose **••• → Reveal in folder** to locate a file,
  including a binary you want to open in another app. To switch projects, use
  **Projects → Open a folder…**.

Switch Markdown and SVG between **Preview** and **Source**. Image previews have zoom
and fit controls. Above 2,500 source rows the viewer draws a scrolling window of
unwrapped lines and shows Markdown as source. Large non-Jac sources above 384,000
characters use plain text. Files above 4 MiB (12 MiB for images) or 250,000 source
rows show their size instead of a preview. Binary files also show metadata.
**Files** is available to the person driving the project. People watching or viewing
a recording can still read the code shown in the architecture.

### Signing in to the host

neojac signs in to a host itself. It reads no `gh`, no credential helper and no token from the
environment, so the view works the same on a machine that has none of them. Until it is signed in,
each tab that asks the host shows **Sign in** in place of what it would show.

- **Through the browser**, where the host knows neojac as an app. **Sign in with a browser** shows
  a code, copies it, and opens the host's page for it; once the code is entered there and neojac
  is allowed, the view is signed in. Nothing is typed into neojac. github.com knows neojac. Another
  host knows it once an OAuth App with the device flow enabled is registered there and git is told
  its client id:

  ```sh
  neojac git config --global credential.https://github.example.com.oauthClientId <client id>
  ```

- **With a token**, where the host knows no app: the card takes a personal access token in place
  of the button. One that may read and write the repository, and its workflows where runs are to
  be started, is enough.
- **The sign-in is kept in neojac's configuration directory**, in the file `hosts`
  ([`NEOJAC_CONFIG_DIR`](../reference/environment.md#read-by-neojac)), which only its owner may
  read: one line for each host, as git's own `store` helper writes them. It is asked what the host
  says of who is signed in before it is kept, so a token the host refuses is kept nowhere.
- **`neojac git` uses it for its transfers to that host**, before the credential helpers git names
  ([Signing in to a server](git.md#signing-in-to-a-server)): once signed in, **Push**, **Pull**
  and **Fetch**, and `neojac git push` in a terminal, need nothing more. A transfer the host
  refuses for want of a sign-in shows the same card.
- **Sign out**, under your account name in **Project**, forgets it.
- **An organization that asks for its single sign-on** refuses a sign-in that has not been through
  it. The view then shows **Single sign-on** with the address the host gave: **Open its single
  sign-on** opens it, and **Check again** reads once it is done. **Sign in again** forgets the
  sign-in, so that one made after the single sign-on carries it.

### Who commits

A commit is by a name and an email address. Where git has none, the Changes tab asks for them
above the message, filled in from the account signed in to the host where there is one, and keeps
them as git's own (`user.name` and `user.email`, for every repository of yours) as it commits.

### Saving and sharing a repository

On **Repo → Project**, choose **Save to Neojac** to save the committed branch to your
developer account. You can also select **Connect GitHub** to sign in and create a repository
under your account or organization. Review the owner, name and visibility before choosing
**Create and push**. To use an existing repository, connect its Git URL and review the
destination before pushing. A push to a public GitHub repository is public on GitHub.

Use **Repo → Share project** to share a committed version. Use **Repo → Publish app**
to distribute an app built from it. See [Sharing and discovery](community.md) and
[Publishing](publish.md) for visibility options and how to prepare a draft.

The architecture in Repo groups changes by module. The Space and app labels come from the
project's archwire. Selecting a module narrows the list of changed files. A commit includes
every staged file, including staged files outside the selection.

## The docs

**Docs** in the top bar shows neojac's documentation, the pages [`neojac docs`](docs.md) prints,
in place of the picture, of the swarm or of the repository. The sessions and the conversation stay
where they are,
so a page can be read beside what an agent says.

- **The map marks the page you are reading.** It sits to the left of the article and moves
  above it when the reading pane is narrow. The code view and the docs use the same Jac lexer.
- **A link to another page moves the reader there**, to the heading it names. The page read and
  its heading are in the address (`#docs=language%2Fwalkers&sect=spawn`), beside what else it
  holds, so an address opens the docs where they were, and the browser's Back goes back.
- **One box searches and looks up.** Typing shows the pages that mention the text, as
  [`docs search`](docs.md#search) finds them, each at the heading it matched. When the text is a
  word `neojac docs <word>` answers with a page or section (a diagnostic's code, a keyword, a command, a rule
  of the grammar), what defines it is the first result. Enter goes to the first result, and Escape
  clears the box.
- **A diagnostic's code opens its entry.** Resting on a diagnostic in the code shows it with its
  code; a click on the code opens the docs at what it means and how to fix it.
- **`×` closes the reader** and returns to the previous view. Choose **Code** to return to
  the diagram directly.

The pages are the ones this neojac carries, read by `neojac code`'s server when the page first
asks for them; [a page served apart](#the-page-apart-from-its-server) asks its server, as it does for
the picture. A recording has no Docs.

## Dark and light

Open **Settings** from the gear in the top bar. Under **Appearance**, choose **Dark** (the
default), **Light** or **System** to follow your device. Under **Palette**, choose **Neutral**
for black and gray or **Blue tint** for cooler shades. Neutral is the default. Changing the
theme keeps your palette.

Both choices take effect immediately. The desktop stores settings, including JacGame Studio
and the initial workspace, in `preferences.json` in its configuration directory.
In a browser the page saves the theme and palette for a year in the cookies
`neojac_theme` and `neojac_palette`. If the host names a `site` in
[`where.json`](#the-page-apart-from-its-server), the choices apply across that domain.

## Working with an agent

The page is also where a coding agent is put to work on the project. An agent is a program that
speaks the [Agent Client Protocol](https://agentclientprotocol.com): Claude, Codex,
Antigravity and the others its registry lists, or one of your own.

**Picking up a conversation.** Select a running session in the sidebar to return
to its live turn. To look for a conversation started outside the desktop, select
the same agent, then choose **Resume from agent** below **New session**. Select
a conversation or use **Load more**. Only sessions for this project appear.
The selected agent must support ACP session listing and loading or resuming.
An agent that supports loading can show the earlier text here. A resume-only
agent keeps the context on its side. Either can decline to open a conversation
that another client is using. [How resuming works](turns.md#resuming-a-conversation).

```sh
neojac agent registry claude                           # what the registry has by that word
neojac agent add claude-acp --env ANTHROPIC_API_KEY    # add one, with the key this shell has
neojac agent add mine -- ./my-agent --acp              # or a command of your own
neojac agent                                           # the ones added, the one in use marked
neojac agent signin codex-acp                          # the ways it offers to be signed in
neojac agent signin codex-acp chatgpt                  # sign it in by one of them
```

- **`neojac agent add <name>`** takes the agent the registry lists by that name: it fetches the
  build the registry pins for this machine and checks it against the registry's digest. One the
  registry gives as an npm package is kept as that package, and whichever neojac starts it runs
  it with its own `npx`: it starts the same from a neojac that was installed, moved or built
  since. npm installs the package when the agent is added, so that its first start fetches
  nothing; a package npm cannot install is not added, and the add says what npm said. After
  `--`, the agent is the command given, started as written, with no shell.
- **Agents in the page leads with three:** Claude, Codex and Antigravity, each a tile with the
  mark the registry gives it, what it is, and **Add**, or **Added** once it is. The registry's
  other agents are under **Other agents**, with a field that finds one by a word. An agent that
  is added carries its mark on its card. The marks are fetched from the registry, kept in
  neojac's store, and drawn in the page's own colour; nothing in one is run.
- **An agent that is being added says how far it is.** The command says what it is doing
  (`fetching claude-acp`, `installing codex-acp`). In the page, Agents shows it above the list
  while the registry's **Add** works: `Fetching Claude Agent: 12.4 of 48.0 MB` with a bar for a
  build that is fetched, `Unpacking...` after it, and `Installing Codex with npm: 17 fetched` for
  an npm package, counting what npm has fetched. No other agent can be added until it is done,
  and the agent is checked as soon as it is.
- **An agent keeps its own sign-in.** One that is signed in by its own command needs nothing more.
  `--env <NAME>=<value>` gives an agent a variable of its environment, such as an API key, and
  `--env <NAME>` takes the value this environment has. The agents and their variables are kept in
  `agents.json` in neojac's configuration directory, which only you can read (on Windows, by
  its access control list), never in the project. **Agents** in the page does the same: it lists the registry, adds from it, and sets
  or forgets a variable, whose value the page is never sent.
- **Open Agents at the foot of the project list to check or change an account.**
  Opening the sheet checks the selected agent. Adding or selecting an agent also checks it.
  The same status appears on the welcome screen, in the sidebar and above an idle conversation.

  | Status | What it means |
  |---|---|
  | **Signed in** | The agent confirmed an account. The card shows its label and the active email or name when provided. |
  | **Sign in required** | The agent says you need to sign in, sometimes only after you send the first message. Choose a sign-in method on its card. |
  | **No sign-in needed** | The agent explicitly says it needs no account. |
  | **Key configured** | A key is saved locally and the agent hasn't verified it. Replace or forget it on the card. |
  | **Account unknown** | The agent hasn't confirmed whether you're signed in. You can check again. |
  | **Ready** | An agent without account reporting or sign-in methods opened a session. This only confirms the connection. |
  | **Connection failed** | The card explains what failed. Fix the issue and select **Retry**. |
  | **Not checked** | Select **Check connection** to ask the agent. |

  **Sign in** may launch the agent's own terminal or open your browser. Follow the instructions
  there. If the agent accepts a key directly, **Use API key** sends it to the agent without
  saving it in neojac. If a sign-in method needs environment variables, the form tells you
  which ones neojac saves locally. The card checks again after sign-in.

  A signed-in agent that supports logout offers **Sign out**. **Switch account** signs out
  first, then lets you choose a sign-in method. Both ask for confirmation because the same
  account may be in use by the agent's CLI or an active session. For agents that manage
  sign-out themselves, use their own app or CLI, then choose **Check connection** under **•••**.

  **•••** also contains **Variables** and **Remove agent**. Removing an agent from neojac
  leaves its account signed in.

  `neojac agent signin <name>` lists methods and their IDs. Use
  `neojac agent signin <name> <way>` to start a terminal or browser flow. For a method that
  takes environment variables, the command tells you which ones to set with `neojac agent add`.

The conversation sits beside the picture. Drag the line between them to resize it.
The two buttons beside the logo show and hide the project list and the conversation
independently. Narrowing the window folds the list. On a phone, the conversation opens
below the picture.

- **Agents work in sessions, as many at a time as you begin.** A session is one conversation with
  an agent, which keeps its own context. The pane at the far left lists
  [the open projects](#what-it-opens) and, under the one the page shows, every session it has
  kept, under what each wants of you:

  | Under | Is a session that |
  |---|---|
  | **Needs you** | Waits for your answer: its agent asked before it acts |
  | **Working** | Has a turn running |
  | **Pinned** | An open session you starred on this device |
  | **Open** | Is idle with its agent still held. A green bar marks a finished turn you have not seen |
  | **Archived** | The agent has stopped and the conversation is kept |

  Use the search field inside a project to filter sessions by title or agent. The star pins
  a session in that project. When an agent reports child sessions over ACP, expand the
  child’s name in the conversation to follow its work, including in Swarm.

  A row says the session's title, its agent, what it is doing or how many turns it has had, and
  when it last did anything. A click shows that conversation beside the pane, opening the session
  again if it was put away. The others go on working. Hover over a row or focus it to rename
  the session, put an idle session away or delete it. A second click on **Delete** removes the
  conversation for good. The agent at the pane's foot opens **Agents**.
  - **New session** opens a draft. With an agent added, choose **Explain the architecture** or
    **Review changes** to add a suggested prompt to your draft. Edit the text before sending.
    The session begins when you send the first message.
  - **When the project list is hidden**, its button shows activity. A session waiting for your
    answer appears above the form. Choose **Show** to go to it.
  - **The agent can use the [store](store.md) across projects.** When an agent supports
    additional directories, neojac includes its store when it opens or resumes a session.
    This lets commands take the store lock and reuse builds in a sandbox that allows writes
    to workspace directories. The agent still controls its permissions. If you set
    `NEOJAC_STORE_DIR`, use a dedicated directory because each session can access the active
    versioned store inside it. Sibling directories stay outside that grant.
  - **The picture shows where the others are.** The box the shown session's agent is in is
    outlined as below; a box another session's agent is working in has a dotted outline.
  - **The sessions share the project's files,** and each agent is told when another is at work.
    So what a turn is said to have changed is what changed in the project while it ran, and
    **Undo** puts back what every session changed since that turn began. It waits until no turn is
    running, and the other sessions and their agents are then told.
- **What is typed at its foot is asked of the agent**, with what the picture is opened on: a layer with
  its modules, a module with its file. A click on a box with Alt or Cmd held adds it too. Each
  is a chip above the text, and its `×` leaves it out. Enter sends; Shift and Enter is a new line.
- **An image goes with what is asked:** a screen capture or a picture, pasted into the text,
  dropped on the panel, or chosen with the button beside Send. Each is shown small above the
  text until it is sent, and its `×` leaves it out; a click shows it whole. A turn takes eight, a
  PNG, a JPEG, a GIF or a WebP of 8 MB at most, and an agent that takes no images is not sent
  the turn: the panel says so.
- **Its first line says what the agent is doing**, and under it is the conversation:
  each turn with what was asked and when, what the agent answered, and its plan when it keeps
  one. The line names a command while the command runs, and says the agent is thinking once
  none of its commands is running.
- **A running turn says how long it has run,** in a line under it, and how long its agent has
  said nothing once that is more than a few seconds: `Turn 3 · 7m 31s so far · nothing from
  claude-acp for 7m 29s`. An agent says nothing while it thinks, while it writes a long command
  and while a command it started runs, and that can be minutes. The agent's program is running
  for as long as the line is there: a turn whose agent has stopped ends, and says so.
- **Each step shows what the agent did.** Click a step to see the command, its inputs and
  output, the files it touched or the diff of an edit. Click a file to open it in the code.
  Failed commands stay collapsed until you open them. Their output appears first. The agent can also report
  an exit code or a signal, even when the command printed nothing.
  When the agent continues, a group of more than three steps folds into a count by kind
  unless a step is open or you have already toggled the group. Click the count to expand it.
  The agent's reasoning, where it shares it, is one line that opens the same way.
- **An image the agent looks at is shown in the conversation,** under the step that read it: a
  screen capture it took, a picture it opened. A click shows it whole.
- **The conversation stays where you are reading it.** While its end is in view it follows what
  arrives; scrolled back, it stays, and **Latest** returns to the end.
- **The picture shows where the agent is.** The box of a file it says it is reading is outlined,
  and a box it has been in stays marked for the turn. **What it changes is seen, not taken on its
  word:** while a turn runs, `neojac code` watches which of the project's files differ from where
  the turn began, and the box of a file that has just changed is outlined strongly, whether the
  agent edited it with its own tools, a shell command or a script. With **Follow** on, the
  picture opens the layer the agent is working in when that is not in view, and from the first
  change of a turn it marks [what has changed](arch.md#what-has-changed---diff) since the turn began, as
  it happens, with the code at the change.
- **What the agent asks to do waits for an answer.** A request is a card with the command or the
  file, and the answers the agent offers, which are sent back as they are; the panel comes
  forward when one arrives. The list beside Follow holds the agent's own modes of asking; neojac adds none and answers nothing by itself.
  **Stop** ends a turn, and answers what is open with a refusal.
- **What is asked while a turn runs waits.** Send is then **Queue**, and the message is shown
  above the form. An agent that takes a message while it works (the Claude adapter does) is given
  it at once: the message then says **Sent**, and it enters the conversation where the agent
  takes it up, between two steps of its work. For any other agent the message says **Queued**,
  with a `×` that takes it back, and is asked as the next turn when this one ends, several of
  them as one. After **Stop**, what was waiting is asked next, sent or not.
- **Plan first asks for the change as architecture before any of it is built.** With it on, the
  agent is asked to change only `archwire.jac` and the declarations in the modules' files, with
  no bodies, and to stop. What it proposes is then on the picture as any change is: a new layer
  or module, a new arrow, the names a wire gained or lost. **Build it** starts the turn that
  writes the bodies; **Discard** puts the files back; another message with Plan first on changes
  the plan. Nothing holds an agent to a plan but what is checked afterwards, and the page says
  what it finds: a plan turn that changed other files names them, and a build says whether it
  kept to the wiring the plan proposed or changed it.
- **Every turn is two checkpoints.** As a turn begins and as it ends, the project as it stands
  is kept as a commit under `refs/neojac/turns/`, which no branch holds and which changes
  neither the index nor a branch. The turn's line says what it changed, as it was counted when
  the turn ended (a turn an earlier neojac kept has no count); **Review** marks that on the
  picture and steps through it in the code, and **Undo** puts the files back as they stood
  before the turn. What is put back is kept too, under `refs/neojac/undone/`. An agent cannot be
  made to forget a turn, so after an undo the next turn starts the agent again, in a new session
  of its own, and tells it what was said and what was undone.
- **The conversations are the project's.** Each session is kept in `.jac/arch/`, which git is told
  to ignore. A `neojac code` started again lists them all, shows the one worked in last and goes on from
  it, and a page loaded again shows the session it was on. A session an earlier neojac kept is
  shown too while its events are the ones this neojac reads; one that is not is listed, greyed,
  and can only be deleted.
- **An agent started again goes on with what it knew, where it can.** A session's agent is
  stopped when its `neojac code` stops and when the session is put away, and is started again by
  the next thing asked in it. An agent that can take up a session of its own again, as Claude
  can, is asked for the one it was in, and answers knowing all of it: what it read, what it
  ran, what it decided. The conversation says so at that turn, *took up its own session
  again*. One that cannot begins anew and is told what was said, in short, and the conversation
  says that instead. A turn that was running when `neojac code` stopped is not taken up: it is
  shown as failed, and is yours to ask again.

An agent is given the project's directory, what was asked, one paragraph that says the
project is Jac, that `archwire.jac` is its wiring, and how neojac is run here, and neojac's own
tools ([below](#neojacs-tools-for-an-agent)). In a directory with no `archwire.jac` the paragraph
says so, and names the skill that starts a project (`neojac skills starting-a-project`). What it may do is
what it asks and is allowed, by its own rules: neojac starts it and relays, and runs none of its
tools.

## neojac's tools for an agent

`neojac mcp` serves an agent the project over the
[Model Context Protocol](https://modelcontextprotocol.io), on its standard input and output.
`neojac code` hands it to the agent it works with; any other agent or editor that takes an MCP
server is given the command `neojac mcp`, started in the project (or with `--project <directory>`).

Platform operations are opt-in. Start `neojac mcp --platform read` to include [discovery](community.md),
project and release details, publication targets, account data, hosting settings and logs.
Use `neojac mcp --platform write` only with an agent you trust to create local files, share source,
publish apps and change hosting. This grants access for the session. There is no extra approval
dialog for individual platform calls. Keep browser sign-in, sign-out, passwords and environment
variable values in the terminal.

Discover the available schemas with `tools/list`. For example, call `platform_explore` with
`{"query":"game"}`, then `platform_clone` with `{"ref":"river/arena@3","directory":"my-game"}`.
Pass `{"workspace":"my-game"}` to `platform_projects_lineage` to trace the clone's origin or
to `platform_publish_targets` to see what you can publish. Check the signed-in developer with
`platform_account` and available storage with `platform_account_usage`. Platform tools return
the same JSON as the [CLI](publish.md#automation) in their text content.
A publish or share requires `agree: true`. Check with the developer before agreeing to terms.
An operation marked with `--yes` in the CLI needs `yes: true`.

| Tool | Answers |
|---|---|
| `architecture` | The picture as `--json` prints it: the layers, or with `focus` a layer opened or a module with everything it takes and gives; with `view` `spaces`, the spaces and the apps |
| `find` | Where a layer, a module or a wired name is: what it is, the module that provides it, its file |
| `changes` | What has changed since a revision (`base`, or where the branch left the main branch): the modules and layers, and each file with its module and its lines |
| `port_preview` | The [port](port.md) plan, unresolved sites and diagnostics for one or more project paths, without writing drafts or replacing the sources |
| `check` | What `neojac check` prints for the project, and the status it ended with. In a project that has [just taken in another game engine](#games-are-made-with-jacgame) it says that too |
| `symbols` | Declarations in a Jac file, with locations, access modifiers, decorators, field types and signatures |
| `docs` | A page or section (`apps/server#who-is-calling`), what defines a word, or the list of pages |

Each call reads the project as it stands.

To preview a translation, call `port_preview` with arguments such as
`{"paths":["shop/mathx.py","web/total.ts"]}`. Each path is a file or directory relative
to the project root. Give at least one path. The tool runs `neojac port --check --json`
and accepts no command-line options.

Read the report in `structuredContent` or as JSON in the text result. Check `status`
first. A `complete` report lists the translations. For a `partial` report, look in
`partial` for each source and its `sites`. Each site records the original code,
why it needs a translation and where it would appear in the draft. Check `refused`
for sources that could not be translated at all. A `failed` report includes the
command's diagnostics in `stderr`. The report also includes `exitCode`. A partial or
failed report is a successful preview. An invalid request or a command that produced
no usable report sets `isError`.

In `neojac code`, the agent also has the following tools for the current session.

| Tool | Does |
|---|---|
| `discover` | Lists the viewer commands, their arguments, required fields and current availability, with `why` where one is not to be had |
| `look` | Shows the agent the picture the person sees: `of` `app` (unless it says otherwise) is the running app as it is drawn now, `neojac` the whole window. In a plain browser, which gives no picture of itself, it is the app's largest canvas |
| `page` | Reads and works the running app's page, the one on show, by `do`. `outline` lists what is on it, each control with a mark that the others take as `on`; `console` and `errors` are what it said and what failed; `wait` waits for a text or an element. `click`, `dblclick`, `drag`, `fill`, `type`, `press`, `hold`, `scroll`, `eval` and `reload` act on it. `of` `neojac` does the same for neojac's own page, within the panels that are the agent's to work |
| `observe` | Reads the active view, selection, visible boxes with dependency counts, camera, source location, history, activity, panels, the App card, Studio with what it says is wrong, and repository state |
| `act` | Runs a named `command` with an `args` object. The viewer reports `applied` with its state, `paused` if following has stopped, or an error |
| `wait` | Waits up to 20 seconds for the top-level fields in `until` to match the observed state |
| `ask` | Presents a `question` with up to twelve optional `choices`. You can edit a suggested answer, write your own or skip the question |
| `app` | Runs the project's apps in the page's [App card](#running-an-app), by `do`: `list` says the apps, what each shows and which is running; `start` runs one (`app`, `args`), waits until it is built and up and says how that went with what it printed; `stop` ends it; `output` is what it has printed; `calls` lists what of it can be called from outside; `call` calls one (`name`, and `given`, its arguments as a JSON object) and gives the status and the answer. `start` refuses a project that has [just taken in another game engine](#games-are-made-with-jacgame) |
| `repo` | Reads [the repository](#the-repository) and its host as the Repo view shows them, with neojac's sign-in, by `ask`: `state`, `log`, `commit`, `diff`, `branches`, and of the host `about`, `found`, `pull`, `pull_files`, `issue`, `workflows`, `runs`, `run` and `job_log`, a job's log up to its first error. With `do`, it acts on the host: a pull request opened, edited, made ready, updated, reviewed, commented on or merged, a thread answered or resolved, reviewers asked, an issue opened or edited, a run or a job run again, a run cancelled, a workflow started. `given` holds what either takes, as a JSON object |

For example, ask the agent to take you to the most recently started workflow still running.
It can read `runs` with `status` set to `in_progress`, compare the runs by `run_started_at`,
then call `act` with `{"command":"repo.open_run","args":{"run":123}}` for run 123.
For a closer look at dependencies, it can open a layer with `architecture.open`, read the
boxes with `observe`, and pass their ids to `architecture.frame` in `boxes`.

- **Looking never takes over.** `look`, and the reading half of `page`, work whether or not the
  page follows the agent. What acts on a page needs **Follow**, and gives way for five seconds
  after you touch the app yourself.
- **The agent works your panels, not your decisions.** In neojac's own page it can use the
  picture, the code, the docs, Studio and the App card. The conversation, the permissions,
  Settings, Agents and publishing are yours: it is told so, and asks you. It never reads a
  password field.
- **Answering a question goes back to following,** since you are with the agent again.
- **Questions are separate from permission requests.** A suggested answer fills the text box.
  **Send answer** sends the text to the waiting agent. **Skip** sends no text. Ending the turn
  closes outstanding questions, which otherwise expire after fifteen minutes.
- **The page goes where the agent shows,** and the conversation has a line for it (**Showed
  logic.calc module**), which a click follows again later.
- **It follows until you look elsewhere.** Once you move the picture yourself while a turn runs,
  the page stays where you put it, and a line above the form says where the agent is (**The agent
  is showing … Go there**): a click goes there and follows again. The next turn follows afresh.
  **Follow**, switched off, keeps the picture where you put it altogether; what the agent shows is
  still offered in that line.
- **The card opens on the app the agent starts,** as it does when you start one, and the
  conversation has a line for it (**Showed the app web**). It is the same app the card runs: you
  see what the agent sees, type into its terminal, and stop it yourself. An agent calls an app as
  a caller from outside who is not signed in, so what needs a signed-in caller answers it as it
  would answer anyone.
- **What `repo` does on the host, you allow first.** A read is answered at once. An act is shown
  in the conversation as a request, with what it is (**Comment on #7, in acme/widgets**) and the
  words it would send, and waits for **Allow** or **Refuse**: nothing is sent to the host before
  you allow it, and the agent is told which you chose, and what the host answered. A turn stopped
  while it waits withdraws it, and one not answered in fifteen minutes is withdrawn too. The tool
  changes nothing of the repository here, and neither signs in nor publishes: an agent commits and
  pushes with its own tools, under its own rules.
- **The tools are their session's alone.** `neojac code` gives each session's agent a key of its
  own. The page accepts only the commands its viewers offer. The key is scoped to the session and
  an agent cannot answer what it asked you, or reach another session, by it. `neojac mcp` started
  by anything else has no such tools.

## The project over time

A project in a git repository has a history: where the branch left the main branch (or the first
commit, where there is nothing since), each commit since, each turn of an agent after the commit
it was made on, what was changed by hand between two turns, what the project held when a turn
began while another session's was running, and the project as it stands when that is not
committed. The turns of sessions that worked at the same time are in the order they were made,
each named with its session. Once there is more than one step it is a slider along the foot of
the picture and, when asked for, a list on the picture.

- **The button at the left of the slider shows the history as a list,** a card over the
  picture's lower left, and puts it away again, as the `×` at the list's head does. The list is
  the history from its newest step down: what is not yet committed first, then each commit with
  the start of its hash and how long ago it was made, an agent's turns in the accent color, and
  where the branch began. Click a step to review its changes in the picture.
  The list stays open as you explore. Click the selected step again to leave the history.

- **The slider, and the arrows beside it, go to a step.** Each step is a dot on the slider, an
  agent's turns in the accent color. The picture is then the project's architecture as it stood
  there, marked with what that step changed from the one before, and the code is that step's,
  with its changes. The picture moves from one step to the next as it does between any two
  pictures, so sliding shows the project take shape.
- **Back to now** leaves the history.

## Running an app

**App**, at the upper right of the picture, opens a card there. In a project whose archwire
declares no [app](../apps/building.md) the card says so, with a declaration to start from. In any
other it lists each app with what it shows:

| An app that | Shows | As |
|---|---|---|
| serves a browser space | **Page**, one for each | The page, in a frame |
| runs a browser space (a desktop app), or a program that opens windows with [`webwindow`](../library/webwindow.md) | **Window** | Each window the program opens, drawn in the card with its title, its menus and its page ([below](#a-programs-windows)) |
| runs a space with an `entry` | **Program** | A terminal for input and output. Programs that connect a native viewport also open the **Viewport** tab. |
| runs a native, node or cpython space with no `entry`, or serves a wasm space | **Calls** | Every function and walker a caller may call, each with a form |
| runs a hermes space (a phone app) | **Phone** | The app as a page, at a phone's size, where its bundler serves it to a browser too ([below](#a-phone-app)) |

**Run** starts `neojac dev <app>` on a terminal of its own. By default a native web server
asks the operating system for a port when it starts. The preview uses the address the server
bound, including after a rebuild. Use `--app-listen` to select a fixed port. The card follows the app.

- **Its state is beside its name:** building, starting, running, the build failed, how the
  program ended. A line runs under the card's head while it builds.
- **Output is that terminal.** It shows the build's steps as they are made, its diagnostics in
  their colors, and what the program prints. It is shown until the app answers; the card then
  goes to the app's page. A click on a tab keeps the card on it.
- **An edit is built as you make it,** or as an agent does. A page is loaded again when its app
  starts again. A build that fails says so, marks Output, and leaves the last build running.
- **Stop** ends it, and the arrow beside it stops it, builds it and starts it again.
- **The card is put away with its ×,** and what is running goes on: **App** then carries its
  name and its state. The arrows at the card's head give it the whole of the page beside the
  conversation, as the documentation has it, and give the picture its place back; in its
  corner, its left edge drags to size it.

**A program's terminal** is a terminal: colors, a cursor, a program that draws its own screen,
and the keys it reads. The field above it is the program's arguments, and **Run again** starts it
with them. Ctrl-C is what it is on any terminal `neojac dev` runs on: it ends `neojac dev`.

### A program's windows

A program the card runs opens no window on the desktop. The card is told each window the
program would open and draws it, so a desktop app is worked on where its code is, and one that
runs on another machine ([hosted](#hosted-for-someone-elses-browser)) is shown at all. It is the
same program, with nothing built for the card: a desktop app's `show()`, a program of your own
that uses [`webwindow`](../library/webwindow.md#shown-by-a-tool), Neojac itself
(`code --window` as the arguments of the app `neojac`, in neojac's own repository).

- **A window is its title bar, its menu bar and its page.** The buttons at the title's right
  minimize it, make it as large as the card, and ask it to close, as the desktop's do: a window
  that asks before it closes asks here. The title is the page's where the program says so.
- **A menu's item does what it does in the program's own window:** the program hears it, its
  page is told it, or it is a role (undo, copy, zoom, full screen, close, quit). An item's key
  works while the page has the keyboard. An item that is checked or off is drawn so.
- **The page is in a frame,** as large as the window's size and made smaller where the card is:
  the size, and the scale it is drawn at, are above it. The arrow beside them loads the page
  again, and the link opens it in a browser.
- **With more than one window** a strip above them lists each by its title, and a click brings
  one forward. A window that is minimized stays in the strip.
- **A folder the program asks for** (`choose_directory`) is asked for in a dialog of the card,
  as a path on the machine `neojac code` runs on. Cancel answers that none was chosen.
- **Someone who [watches](#one-who-drives-and-those-who-watch)** sees the windows and chooses
  nothing from their menus.

What a window of the desktop has and one drawn in the card has not:

| | In the card |
|---|---|
| Files and folders dropped on the window | Are the browser's, and the program hears no drop |
| What the system asks the program to open, and what it opened lately | Nothing is asked, and no one is told |
| Where a window was (its `name`) | Not kept: the card places and sizes it |
| The web view's own storage | The browser's, for the page's origin |
| A page that is not a neojac page | Is shown, and hears nothing of the window: no `tell`, no key of a menu's item, no edit role. The window says so |
| A page whose server lets no other origin frame it | A link, which opens it in a browser |

### A phone app

A phone app is drawn in the card as a page, in a frame of a phone's size, where its bundler's
dev server serves it to a browser as well as to a phone. Expo's does, once the space's npm tree
has `react-dom` and `react-native-web` ([UI bindings](../apps/ui-bindings.md#expo)); without
them **Phone** names the packages it lacks. An edit shows there as Metro's fast refresh gives it.

- **The sizes above the frame** are a phone's, a small phone's and a tablet's, and the button
  beside them turns the frame on its side. The arrow loads the page again.
- **It is the app's web form,** not a phone: `Platform.OS` is `web`, a component is drawn by
  `react-native-web`, and a module that is native code alone (the camera, the sensors) has
  nothing behind it. A space the app calls answers a page as it answers any other origin
  ([Building apps](../apps/building.md)).
- **A phone or an emulator** loads the app from the same dev server, at the address Output
  shows, as it does under `neojac dev`.

**Calls** lists what the build says of the app ([Building apps](../apps/building.md#what-of-an-app-can-be-called)):

- **Each call says who may call it:** open (`:pub`), signed in (`:prot`), the project's own
  (untagged, which another space of the project calls), or in the page (a wasm space's).
- **A click opens its form:** a field for each parameter, by its type. A number, a text, a
  switch for a `bool`, a list for an enum; anything else is JSON, begun with the type's shape. A
  parameter with a default is left out when its field is left empty.
- **Call sends it** and shows the status, the time and the answer. A call that needs a signed-in
  caller is sent with the session token written at the head of the list, and one of the
  project's own with the deployment's key, which `neojac code` gives the app it runs.
- **A wasm space's function runs in the page of `neojac code`,** loaded as a page of the app loads it. It
  takes and gives numbers.
- **The address beside a call is where it is declared:** a click shows the code.
- **OpenAPI** is the calls over HTTP as an OpenAPI 3.1 document.

On Windows the terminal is a pseudo-console of the card's size, which Windows draws: the program sees a terminal there as it does on a pty elsewhere, and reads what is typed. Ending it closes the console, which ends every process on it.

## Hosted: for someone else's browser

`neojac code` can be run where someone else works: in a machine a hosting service gives a project,
with its page served by that service at an origin of the service's own. The server then answers
only a caller the host vouches for, and its own page is told of no server:

```sh
neojac code --listen 0.0.0.0:8090 --secret /run/workspace/secret --workspace shop-1 \
    --origin https://code.example --address https://shop-1.workspaces.example
```

```text
shop is served at https://shop-1.workspaces.example/ for workspace shop-1
It listens at 0.0.0.0:8090.
```

| Option | Says |
|---|---|
| `--secret <file>` | The file that holds the workspace's secret, at least 32 bytes (the space around them aside). The server makes no key, and its `where.json` is not found: it answers a caller with a token signed with this secret, and nothing else. The file is read again whenever it changes, so the secret is replaced while the server runs; while it cannot be read, or is shorter, every token is refused, and one line on the standard error says so |
| `--workspace <name>` | The workspace a token must name |
| `--origin <origin>` | An origin whose page may ask the server, as `https://code.example`: a scheme and a host, with a port where it has one. Once for each. A browser lets a page of no other origin read an answer |
| `--address <address>` | The address the server is reached at, behind a gateway: what it prints |
| `--app-listen <address \| port>` | Where the app the page runs (`neojac dev`) listens, in place of a free port of `127.0.0.1` |
| `--app-address <address>` | The address that app is reached at, which the page frames |

`--origin` and `--workspace` need `--secret`, and so do `--app-address` and an `--app-listen` of
an address that is not the machine's own (`127.0.0.1`) or all of them (`0.0.0.0`): the page
`neojac code` serves itself frames the app at `127.0.0.1`, and a host's page says where it frames
it. With none of them, `neojac code` is as above: it serves its own page, to its own key.

### The page apart from its server

The page is a space of neojac's own app, which neojac carries as every app carries its pages, and
a host serves its files at any path it likes: `index.html` at an address that ends in `/`, and
the rest under `page/` beside it. Every address in the page is relative to where it was loaded from, so a host
serves one page for each release of neojac it holds, each at its own path
(`https://code.example/r/0.5.8/`), and each speaks to a server of its release, since a page and its
server speak one version of the [turns protocol](turns.md).

A host gets a release's page from that release: `neojac code --page <directory>` writes the files
it carries into the directory as a host serves them, `index.html` and `page/` beside it, and
exits, opening no project and serving nothing:

```sh
neojac code --page /srv/code/r/0.5.8
```

```text
neojac code's page is written in /srv/code/r/0.5.8
```

`--page` is refused with `--listen`, `--secret`, `--address` and `--record`.

| A host serves | With |
|---|---|
| `index.html` | `Content-Type: text/html; charset=utf-8`, and the content policy below |
| `page/**/*.mjs`, `page/**/*.js` | `Content-Type: text/javascript; charset=utf-8` |
| `page/**/*.css` | `Content-Type: text/css; charset=utf-8` |
| `page/**/*.map`, `page/static/code.files.json` | `Content-Type: application/json` |
| `page/static/code.files/**/*.woff2` | `Content-Type: font/woff2`: the page's fonts, Geist and Geist Mono, with their licences beside them |
| `page/static/code.files/**/mark.svg` | `Content-Type: image/svg+xml`: neojac's mark |
| `where.json` | `Content-Type: application/json` and `Cache-Control: no-store`, made for each visit |

`neojac code` serving its own page sends it with this content policy, and the policy holds for a
host too:

```text
default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline';
img-src 'self' data: blob: https://avatars.githubusercontent.com; media-src 'self' data:;
connect-src 'self' http://127.0.0.1:*/__neojac/desktop/switch http://127.0.0.1:*/__jac/app/ready http://localhost:*/__jac/app/ready;
frame-src http://127.0.0.1:* http://localhost:*; object-src 'none'; base-uri 'none';
frame-ancestors 'self' http://127.0.0.1:*
```

`img-src` names where github.com keeps the pictures of its accounts, which
[the repository](#the-repository) shows beside their names; an account of another host is shown by
its name alone.

The page checks that the browser can reach a local app before loading its preview.
It sends a credential-free `HEAD` to `/__jac/app/ready` on the app's port, which
answers with an empty 204. This matters when the browser and the app run on
opposite sides of a port forward.

`frame-src` is where the app the page runs is (`--app-address`'s origin, where one is given). A host
adds its server's origin to `connect-src`, so that the page may ask it, and the app's origin to
`frame-src`, so that the App card may frame it: `connect-src 'self'
https://shop-1.workspaces.example; frame-src https://app.shop-1.workspaces.example`. A recording's
files at another origin are added to `connect-src` too.

`frame-ancestors` is who may frame the page: a page of its own origin, and one at 127.0.0.1, which
is where the App card of another `neojac code` is when the app it runs is Neojac, whose window shows
this page. The page asks its server nothing without the key its address carries, so a page that
frames it has that key already. A host names the origins that may frame the page it serves.

As it loads, the page asks for `where.json` beside itself (relative to its own address), never
cached, and asks the server that names:

```json
{"server": "https://shop-1.workspaces.example", "token": "eyJ3b3Jr...", "expires": 1767225600}
```

| Field | Says |
|---|---|
| `server` | The server's address. Everything the page asks (the protocol, the picture, the code, the language server's relay, the app's card) goes there, as [calls](#what-the-page-asks) |
| `token` | The token the page sends with each request, as the `Authorization` header's bearer: never in an address |
| `expires` | When the token expires, in seconds since 1970. Halfway there, or a minute before if that is sooner, and whenever the server refuses it, the page asks for `where.json` again and goes on with what it then says, without loading again. With `recorded`, when to ask again |
| `recorded` | In place of `server`: where [a recording](#a-recording-a-project-with-no-server)'s files are |
| `apps` | With `recorded`: an address for each app, by its name, whose page the App card frames |
| `notice` | A line the page shows at its top, as it is: who drives, say |
| `until` | A time, in seconds since 1970, the page counts down to beside the notice |
| `queue` | How many wait, which the page shows as `3 waiting` |
| `project` | What the host calls the project, which the page shows as its name in place of the name of the directory the server runs in |
| `site` | The domain the host serves its pages under (`neojac.dev`), for which the page keeps [its theme](#dark-and-light): a choice made on one of the host's names holds on all of them |
| `agents` | What its host says of the workspace's agents, which the Agents panel shows in place of adding one: `host` (true), `platform` (whether the host offers an agent of its own), `own` (whether a key of the account's own is given), the allowance of the host's agent (`dollars`, `used`, `left`) and the `console` where a key is given |

**What `where.json` says next takes effect in the open page.** A token of another role makes a
watcher the one who drives, with the controls, or the one who drove a watcher, without them, and
the session shown stays shown. A recording in place of a server, or a server in place of a
recording, moves the page from one to the other: it draws the picture again and reads the
session it shows from its start. A host makes the change take effect at once by replacing the
workspace's secret: every token made with the old one is refused, and each page asks for
`where.json` again. The page shows `notice`, `until`, `queue` and `project` and nothing more, and
does nothing because of them.

`neojac code` serving its own page answers `where.json` itself, with no server named: the page's
own.

The server answers a page of an origin `--origin` names with CORS that names that origin, as
every app's server does for the origins it is given ([Serving a space](../apps/server.md)): each
answer has `Access-Control-Allow-Origin` with it and `Vary: Origin`, and a preflight (`OPTIONS`)
is answered 204, allowing the headers `Authorization` and `Content-Type` for 7200 seconds. It
never answers `*`, and never with a cookie.

### What the page asks

The page's server is the server of neojac's own app, and what the page asks of it are calls of
functions, as any app's page calls its server ([Crossings](../apps/crossings.md)):

```text
POST <server>/__jac/call/neojac/neojac.tools.answers/<function>
Authorization: Bearer <the key, or a token>
Content-Type: application/json

{"args": {"focus": "layer:core", "view": "layers"}}
```

```json
{"ok": true, "data": "{\"project\": \"shop\", \"stamp\": 4, ...}"}
```

An answer is JSON text in `data`, to be read again as JSON, but for `stamp`, which is a number.
A caller with no key or token, or one that is refused what it asks, is answered 401:
`{"ok": false, "kind": "rejected", "detail": "..."}`.

| Function | Asks for |
|---|---|
| `picture(focus, view, profile, diff, base, at)` | The picture with layer summaries, contents, project name and stamp |
| `source(file, line, diff, base, at)` | A file's lines |
| `find(q)` | What a word names |
| `stamp(client)` | The picture version, updated when project files, the Git branch or HEAD change. Reading history leaves it unchanged. |
| `docs_nav()`, `docs_page(page)`, `docs_find(q)` | [The docs](#the-docs): their map, a page, a search |
| `turns(said, reads)` | One message of the [turns protocol](turns.md), as text: with `reads` true a method that changes nothing, which one who watches may ask; without it, any |
| `lsp_taken(client)`, `lsp_send(client, said)` | The language server's messages for a client of it, and one sent to it |
| `app_state(since)`, `app_calls()`, `app_openapi()`, `app_told(said)` | The running app: its state and output, what of it can be called, and what its card does |
| `terminal_told(said)` | The local [project terminals](#project-terminals). A driver can list, start and stop shells, send input, resize a terminal and read its output by offset |
| `signin_told(said)` | An agent's own sign-in, on a terminal |
| `repo(said)`, `repo_told(said)` | [The repository](#the-repository): what `said` asks to read of it or of its host (`ask`), which a watcher may ask except for `files`; and what it is told to do (`do`): a change to the repository, a sign-in to its host or a sign-out, a repository published, an act on the host |
| `projects()`, `projects_told(said)` | The projects this machine has opened, each with whether it is `open`, whether a `neojac code` serves it and, of an open one that is served, what that one is doing (`busy`: how many sessions are `working`, how many `asks` wait for an answer, whether its `app` runs, how many `terminals` are running, and the `states` of the sessions that work or wait); with the repository that is being cloned and how far it is (`cloning`). And one opened (`open`, on a `session` where one is named), closed (`shut`), made (`create`) or cloned (`clone`, with the address it is cloned `from` and the directory it is cloned `in`). `leave` is what a server tells the one that serves a project that was closed: one started for a page ends, and any other goes on |
| `window_told(said)` | What a page in [a window of the app's](#what-the-app-keeps) asks of its window, which the server asks the app: what it `shows` (its view, its theme, its project and whether it is in `front`; the answer `goes` where the window was told to go), that it `close`, that the app `restart`, from the welcome that the app `choose` a folder to open, that it `pick` a directory for a field, or that it `reveal` a path in this project in the file manager |

A server that shows [the welcome](#the-welcome-no-project) answers `docs_nav`, `docs_page`,
`docs_find`, `turns`, `signin_told`, `projects`, `projects_told` and `window_told`, and refuses
the rest.

Beside them the server answers `GET /activity` to [its host](#one-who-drives-and-those-who-watch),
and on this machine to its key, by which the app asks it before a window closes,
`GET /where.json` to its own page, and `GET /app/modules/<name>.wasm?key=<key>`, a module of the
running app that its card calls in the page.

### Who may ask: a token

The host makes a token for one workspace and one role, for minutes, with the workspace's secret:

```text
token   = base64url(payload) "." base64url(HMAC-SHA256(secret, base64url(payload)))
payload = {"workspace": "shop-1", "role": "watch", "expires": 1767225600}
```

base64url is unpadded, and the signature is of the first part as it is written. The server
refuses a token whose signature is not the one the secret makes (compared in constant time),
that names another workspace or a role other than `drive`, `watch` and `host`, that has expired, or that
expires more than an hour on. It writes neither a token nor the secret anywhere. A secret is a
workspace's alone: one that could make tokens for two workspaces would let a caller of one ask the
other.

### One who drives and those who watch

A token's role is what its holder may do:

- **One who drives** may do everything the page offers, as the person who ran `neojac code` may.
- **One who watches** reads everything the page shows, as it happens: the picture, the code, each
  session and its events, the history, the repository with what its host holds, and the app's card
  with its state, its output and its page. It changes nothing: the server refuses it a prompt, an answer to an agent, an undo, an agent
  added or a variable set (the [turns protocol](turns.md#methods) declares which methods a watcher
  may call), the repository or its host changed, a sign-in to the host, the app started, stopped,
  typed to or called, and the language server asked anything but what reads.
- **The page shows which it is.** Watching, it says **Watching** at the top left, and has no form
  to ask with, no Stop, no Undo, no Agents and no Run: nothing it would be refused.
- **A hosted workspace's agents are its host's.** Its host writes them where `neojac code` reads
  its agents ([Working with an agent](#working-with-an-agent)); the one who drives chooses which of
  them a new session uses, and the server refuses everyone adding an agent, removing one, setting a
  variable of one and reading the registry. The Agents panel shows what `where.json` says of them
  (`agents`) and where a key of one's own is given.
- **The host itself** holds a token of the role `host`, which a page never has. It asks for one
  thing, `GET /activity`, and is refused everything a page asks; a page's token is refused
  `/activity` (403). The answer says whether anybody is there and whether anything is working, so that
  the host puts a workspace to sleep only when neither is so:

  ```json
  {"asked": 1767225000, "working": 0, "app": false}
  ```

  `asked` is when a page last asked anything, of any role, in seconds since 1970 (0 when none has);
  a host's own asking is not counted. `working` is how many turns run, in any session, and `app`
  whether an app the App card started is running.

Many watch at once at little cost. The page asks what it reads of a session with `turns` and
`reads` true, which changes nothing, and a session's events by runs of 64
([turns](turns.md#sessions)), so that whatever stands in front of the server may keep answers:
a whole run's (`result.whole` is true) never changes, and the server keeps each it has given. A
host that gives everyone who watches one token, and answers their reads itself, keeps a whole
run for good and any other read for a second.

### Behind a gateway

- **It is told its address.** `--address` is what it prints. `--listen 0.0.0.0:<port>` listens
  on every interface of the machine.
- **Nothing streams.** The page asks, every second or less, for what has changed: a session's
  state and its events, the picture's stamp, the language server's answers, the app's output. A
  gateway passes plain requests, and needs nothing for a stream, a WebSocket or an upgrade.
- **A request takes up to a minute:** a call of the app's waits for the app for 60 seconds at most,
  and the first answer of the language server waits for it to start. A gateway in front allows a
  minute. Each request is answered in a thread of its own, so a long one keeps no other waiting.
- **The app the page runs** listens where `--app-listen` says, and the page frames it at
  `--app-address`: a gateway gives it an address of its own, apart from the server's.

## A recording: a project with no server

Recordings include session logs and images. To let visitors explore the architecture and
committed source of a public project, [share a project version](community.md#explore-a-shared-version).
Sharing generates the diagrams separately and does not upload a Desktop session recording.

`neojac code --record <directory>` writes what the page shows of the project into a directory, as
files that the page reads with no server behind them:

```sh
neojac code --record shop-recording
neojac code --record shop-recording --at v1.2   # the project as it stood at that revision
```

```text
shop is recorded in shop-recording: 214 answers
```

| What is recorded | |
|---|---|
| The picture | At every layer and every module, of the layers and of the spaces with each profile, each with and without [what has changed](arch.md#what-has-changed---diff) |
| The code | Each module's file and `archwire.jac`, and each file that has changed, with and without its changes |
| The history | Each step, with its picture and the code it changed |
| The sessions | Each session the project keeps: its state, its whole log, and the images its turns hold |

Each is the answer the server would give, a file of its own under `answers/`, and `record.json`
maps what the page asks, written as an address (`/picture?focus=layer:core&view=layers`), to its
file. A page told `{"recorded": "<where the files
are>"}` by `where.json` reads them and says **Recorded**: it changes nothing and asks no language
server, and a name in the code says nothing when rested on. It has no Docs. Its App card frames the address
`where.json` gives the app by its name in `apps`; an app's page as files is made by its own build
(a wasm space's). What the recording does not hold (a layer opened at an earlier step, a name looked
up with Find) is not shown.
