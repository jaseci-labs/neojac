---
description: The store - where neojac keeps what it compiles, fetches and writes out of itself, what holds each thing there and collecting what nothing holds, NEOJAC_STORE_DIR, neojac store, a project's .jac/roots and .jac/state, builds running at once, and exactly when a build or a module is compiled again.
keywords: store, neojac store, store collect, collect, NEOJAC_STORE_DIR, CACHEDIR.TAG, roots, .jac/roots, .jac/state, carried, up to date, incremental build, rebuild, build cache, cache
---
# The store

A build compiles each module on its own and keeps what it compiles in the store: one directory of yours, shared by every project, every working tree and every neojac you run. A rebuild compiles only what an edit changed, and a build with nothing changed does nothing at all.

```sh
neojac build main.jac -o main     # compiles main.jac, what it imports, and the runtime's modules
neojac build main.jac -o main     # nothing changed: does nothing
```

On a terminal the second build says so:

```text
✓ main is up to date
```

A release of neojac carries its runtime compiled, so the first build of a program compiles the program's own modules and takes the runtime's from the release ([below](#what-a-release-carries-compiled)). A neojac built from source carries none, and its first build of anything compiles the runtime's modules too; every later build, of any program, finds them in the store.

The store keeps more than compiled code: what neojac fetches (a target's Rust standard library, the browser `neojac browse` drives, an agent from the registry), and what it writes out of itself for a tool that opens a file by its path ([below](#what-neojac-writes-out-of-itself)). Each thing is kept while something holds it, and taken out by a collection once nothing does ([What holds a thing](#what-holds-a-thing)). Nothing is kept or taken out for its size or its age.

## Where it is

| Platform | Directory |
|---|---|
| macOS | `~/Library/Caches/neojac/` |
| Linux | `$XDG_CACHE_HOME/neojac/`, or `~/.cache/neojac/` when `XDG_CACHE_HOME` is unset |
| Windows | `%LOCALAPPDATA%\neojac\` |

`NEOJAC_STORE_DIR` names another directory, which is then the store itself:

```sh
NEOJAC_STORE_DIR=/tmp/jacstore neojac build main.jac -o main
```

`neojac store` says where the store is, and which projects hold what is in it:

```text
$ neojac store
The store is /home/me/.cache/neojac.
2 projects hold what their latest builds name in it:
  /home/me/work/shop
  /home/me/old/demo (gone: `neojac store collect` forgets it)
```

## What it keeps

| In the store | What it is |
|---|---|
| `CACHEDIR.TAG` | The file that marks the directory as one that can be made again ([the cache directory tag](https://bford.info/cachedir/)), so backup tools can leave it out |
| `content/` | Each thing kept, under the digest of its content: a file, or a directory with its listing beside it (`<digest>.tree`: each file's digest, size and mode; the directory's digest is the listing's). A thing is written once and never replaced |
| `actions/` | A record for each thing neojac made or fetched: what was made, by its digest and size, for the inputs it was made of. The next command that needs the same thing finds the record and takes what it names |
| `carried/<id>/` | What a neojac carries, written out a part at a time ([below](#what-neojac-writes-out-of-itself)) |
| `names/<id>/` | Links to a neojac under the names other tools start it by ([below](#what-neojac-writes-out-of-itself)) |
| `holders/` | Each file that holds things in the store while it stands as it was: each neojac, with the digest that tells it from every other, computed once for each executable; and each program built with a path into the store ([below](#what-holds-a-thing)) |
| `projects/` | The path of each project whose builds hold things here, so a collection can tell one that is gone |
| `kept/` | What holds things for you rather than for a project: the browser `neojac browse` drives, each agent fetched from the registry |
| `runs/` | A directory for each command running now: a lock it holds, what it has named in the store, and its scratch. It is removed as the command ends |
| `claims/` | An empty file for each Rust crate and build script's run being made, and for each project whose wiring is being judged, which the command doing it holds a lock on ([below](#builds-running-at-once)) |
| `collect.lock` | The lock a collection holds alone ([below](#builds-running-at-once)) |
| `user/` | What changes over time and so has no digest: the Android SDK `sdkmanager` keeps ([Expo](../apps/ui-bindings.md#expo)), the agents' registry as last fetched. A collection never touches it |

An action's record is found by its inputs, and never by where a project stands. Another working tree of a project, a copy of it, or a CI runner with the same store, makes nothing that is there already.

What is kept this way:

- each Jac module compiled for a target, each C file, each C module's interface, each Rust crate, and the shared library a plain build links a program's Rust modules into ([build](build.md#--release));
- what a build learned of Python packages' and npm packages' types, and what each of a project's files in another language imports, read once by its own language's engine;
- what neojac fetched: a target's Rust standard library and what it compiled of it ([Rust](../interop/rust.md)), the TypeScript it reads npm types and a project's TypeScript with, for a neojac that carries none, the browser `neojac browse` drives ([browse](browse.md#the-browser)), an agent from the registry, a JDK for an Android build, and another platform's neojac ([build](build.md#--target-building-for-another-platform)).

A compiled Jac module is kept under a hash of the code generator (LLVM, and neojac's use of it to compile a unit), the target and the module's content, so a module that no edit touched is never compiled twice, by any build of neojac with that code generator: a neojac built from an edited compiler compiles again only the units whose code it generates differently. A C file is kept under the Clang that compiles it, its command line and every file it read, so it is compiled once for every copy of a project, every install of the same release, and every neojac with the same Clang. In a project, a program's C files are looked up together first: when no file any of them read has another size or time than at the last build, each one's object is the one that build found.

A Rust crate is kept under the rustc that compiles it, its command line and every file it read, each named by what it holds: the standard library's crates by where they are in the toolchain, not by where the toolchain is. Two neojacs with the same Rust toolchain, in two checkouts or two installs, compile a crate once.

### What a project keeps

What a tool writes again and again as a project is worked on is not a thing with a digest, so it is the project's, in its `.jac/` ([Projects](projects.md#what-neojac-writes)):

| In the project | What it is |
|---|---|
| `.jac/roots/` | One file for each output a command made (a build's program, a check's program, an `emit-js` or `emit-py` directory, a virtual environment), naming what of the store that output was made of ([below](#what-holds-a-thing)) |
| `.jac/state/` | What a tool keeps and changes over time: rustc's incremental directories, cargo's plans, each build script's output directory (its `OUT_DIR`), what a build recorded of the project's Rust modules and C files, what a build takes modules by ([below](#modules-taken-from-an-earlier-build)), and the language server's index ([lsp](lsp.md#which-program-a-file-is-checked-in)) |
| `.jac/build/` | The record of what each build read ([below](#when-a-build-has-nothing-to-do)) |

A build script's output directory is one for each crate it builds, as cargo keeps one: the next run's directory replaces it only once that run succeeded, so a script that fails leaves the project as it was.

### What neojac writes out of itself

A release of neojac is one file, which carries its runtime, its toolchain and its documentation inside itself, compressed ([What one download contains](../start/index.md#what-one-download-contains)). neojac reads Clang's headers from there as it compiles. Everything else is opened as a file by something that takes a path (the linker, `rustc`, CPython, Node, an editor that goes to a definition in the runtime), so neojac writes it out the first time it is needed, a part at a time, and reads it there from then on. It never writes beside its own executable, so a release may be installed read-only.

| In the store | What it is |
|---|---|
| `carried/<id>/` | The parts written out, laid out as they are named inside neojac: `rt/`, `lib/targets/<target>/`, `lib/cpython/lib/`, `lib/rust/`, `lib/objects/`, `lib/typescript/`, `docs/`. `<id>` names everything a neojac carries, so each release has its own, and two installs of one release share it |
| `names/<id>/` | Links to neojac under the names other tools start it by: `rustc`, `cargo`, `rustdoc`, each target's C compiler and archiver, which a crate's build script runs, and `python3.15` and `node`, each in a directory of its own, which a virtual environment, an npm script and `process.execPath` name. Started by one of those names, neojac is that tool. On Windows each is a small launcher in place of a link (`python\python.exe` for Python), which carries the path of the neojac that made it and the directory `NEOJAC_CARRIED` named for it, so it runs that neojac in any environment |

For a neojac built from source alone, CPython and Node are each linked of the archives of its checkout, the first time it needs them, as the shared library neojac loads into its own process and a program using Python or npm links; it says `building this neojac's CPython`. The library is kept as any made thing is, and held by that neojac. A release carries both already linked ([below](#what-a-release-carries-compiled)) and links nothing.

Another platform's neojac of the same release is fetched the first time a build for that platform needs what only that one carries: its C libraries, its CPython, its Node ([build](build.md#--target-building-for-another-platform)). It is checked against the release's checksum, kept as any fetched thing is, and read as neojac reads itself, its parts written out under `carried/` too.

- A part is written under a name of its own and renamed into place whole, so two commands that need the same part at once both find it complete.
- Nothing here is ever out of date: a part is named by the neojac that carries it, and a library neojac linked of its parts by the neojac and the parts it was linked of. Delete any of it, or all of it, and the next neojac command that needs a part writes it out again. Until one does, what reads a part by its path without neojac finds it gone: a program a plain build linked with Python, which reads the standard library there ([Python](../interop/python.md#what-a-program-using-python-carries)), and a virtual environment's `python` started by itself.
- A neojac built from source carries nothing: it reads the directory [`NEOJAC_CARRIED`](../reference/environment.md) names, where it stands, and writes no `carried/`. Its names are made in `names/` all the same.

### What a release carries compiled

A release is built with its runtime already compiled for its platform, and a build reads that as a layer under the store: what the store does not hold is looked for there, under the same name, before anything is compiled.

| In `carried/<id>/lib/` | What it is |
|---|---|
| `objects/<platform>/` | The compiled units of the runtime's and the standard library's modules, and of the standard plugins, with each module's record ([below](#modules-taken-from-an-earlier-build)), what the ownership check found of it, what each of its functions can raise, and its interface, which is what the rest of a program reads of it: what the release's own build and check made of two programs: a plain one that imports every module of the runtime and of the standard library a program can import on the platform, and an app |
| `hosts/<platform>/` | CPython and Node, each as one shared library with what Jac code reaches it through (`libneojac-python`, `libneojac-node`; on Windows `neojac-python.dll` and `libnode.dll`, each with its import library). neojac loads each into its own process to be `neojac python`, `neojac node`, `neojac npm` and `neojac npx` and to do its own work with packages, and a program that uses Python or npm links the same library and has a copy beside it. The release's build links them, on every platform, so nothing is linked on your machine and a release carries none of the archives they are made of |
| `typescript/<version>/` | The TypeScript neojac reads npm types and a project's TypeScript with, so a first check needs no network for it |
| `held/<package>.<space>/` | The pages a package neojac carries serves of its own (stdjac's sign-in pages), compiled to JavaScript, so an app's build compiles none of them |

- A unit is taken when the program's code for that module is the code the release compiled: the store names a unit by its content, and so does the release.
- A module's record is taken when what the module can see is as the release saw it: its own source, what the modules it imports declare, and the build's options. A plain build's code for a module assumes nothing of the rest of the program: where a field of a class lies is read from the program's own unit, and which method a call reaches from the table of the object's own class, so a program's own classes, and its overrides of the runtime's methods, change none of the runtime's code.
- What is compiled on a first build is then the program's own: its modules, with what the compiler makes for its types (a generic function called with one, the codec of a node), and the program's unit. An app's plan and its pages are data in an object of the program's own, which the runtime's code reads, so no module of the runtime is compiled for one app.
- What the ownership check found of a carried module, and what its functions can raise, stand for a program the same way: by the module's own source, what the modules it can see declare, and the options. A first build or check then analyses the program's own modules. A program's own modules are not among what a carried module's analysis read, so they change none of it.
- A module the release carries is read by its interface: its declarations, and the bodies that are compiled into their callers. None of its other bodies is read, so a first build parses and checks the program's own source. An interface is in two records: what the module's source says, and what its analysis found, which is kept for what the module sees (each module it can reach, with its source and the plugins the project binds into it). A module of stdjac or a plugin sees what the project binds, so the release's record of it stands for a project bound as the release's app is; for another, the first build reads and checks the module and keeps its own record in the store, beside any other program's. A module that asks a question of the whole program at compile time (stdjac's routes, which read every `@restspec`) is read and checked by every build. A build whose settings are not the release's own reads the runtime where it stands, bodies and all, and compiles it once into the store: one with reference counting or without a collector, one that enforces a memory rule, a `--release` build, and a build for another platform.

A neojac built from source carries none of them, and reads the directory [`NEOJAC_CARRIED`](../reference/environment.md) names: its build lays `lib/objects/`, `lib/typescript/` and `lib/held/` there, with an `ID` that names the neojac that made them. The records there, the library and the pages are taken by that neojac alone; another one, built later from changed source, takes the units, which are named by their content, and makes the rest itself.

## What holds a thing

A thing in the store is kept while something holds it, and by nothing else:

- **A project's latest builds.** When a command succeeds in a project, it writes one file in the project's `.jac/roots/` for the output it made, named by the command and the output (`build <out>`, `check <program>`), naming everything of the store it took or made for it. It replaces the file the last such command wrote, whichever neojac ran it: a `--release` build of `-o main` replaces what a plain build of `-o main` held. A command that fails leaves the last one's file as it was.
- **You.** The browser `neojac browse` drives and each agent fetched from the registry are held in `kept/`, for whichever project uses them; removing an agent lets it go.
- **A neojac that stands as it was.** Each neojac holds what it wrote out of itself (`carried/<id>/`), its `names/<id>/`, and the CPython and Node it linked of its parts. Replaced (by `neojac update`, or an install over it) or deleted, it holds nothing.
- **A program built with a path into the store, while it stands as it was built**, by its size and time: a plain build's program that loads its Rust modules' library from the store ([build](build.md#--release)), and one that reads Python's standard library where neojac wrote it out. Deleting the program, or building another over it, lets them go. A copy of the program, or the program moved elsewhere, holds nothing: once what it reads is collected it does not start until it is built again. A program built with `--release` or for a place holds what it needs itself, and reads nothing here.
- **A command running now**, for everything it has named in the store, from the moment it names it.

### Collecting what nothing holds

`neojac store collect` takes out of the store what nothing holds, and says how much:

```text
$ neojac store collect
Collected 1834 entries of the store /home/me/.cache/neojac, 912.4 MB, and forgot 1 projects that are gone.
```

- A project is gone when its `.jac/roots/` is: a project deleted, moved, or whose `.jac/` was removed. The collection forgets it, and what only it held goes. `neojac store` lists such a project as gone until then.
- A neojac or a program that no longer stands as it was is forgotten the same way, and so is the directory of a command that ended without removing it (one that was killed).
- Nothing is taken out from under a command: a collection keeps everything a running command has named, and a command names a thing before it looks for it or makes it.
- A thing that a build needs and a collection took out is made again by that build, or fetched again.

A neojac run for the first time (a new release, or one built again) starts a collection by itself where the store holds anything that is not its own: another neojac's, a project's, a program's or yours. It runs in the background, apart from the command's own work, which waits for none of it. That is the only collection that happens without `neojac store collect`: between collections the store keeps what builds left behind, and each new neojac's first run takes out what nothing holds any more.

Deleting the whole store when no command is running is safe too: the next command makes it again, and compiles everything once more. A program that reads from the store (above) does not start until it is built again.

### Nothing taken on trust

- **A thing is whole or not there.** It is written under a name of the command's own, written through to the disk, and only then renamed into place, so a machine that stops keeps a thing whole or does not have it at all.
- **Its size is checked every time it is taken.** Each thing an action's record names must have the size the record says.
- **Its digest is checked the first time a project takes it**, when it is not among what the project's `.jac/roots/` already names. A command that runs for no project checks the size alone.
- **One that fails either check is taken out and made again.** No build fails for it.

## What an edit compiles again

- An edit compiles again only the units it changed: the module's own, the program's own unit, and a unit that took in a copy of a function the edit changed, to inline it ([build](build.md#--release); a `--release` build takes in more).
- A unit's source positions, the files, lines and columns its tracebacks print, are a part of the unit of their own, which holds no code. A line added above a function compiles that part again, and none of the unit's code: every part of code is found in the store. A traceback prints the path the build was given for the file, as before.
- A plain build's unit of a module is the same in every program that imports the module, so one program's build uses what another's compiled: the runtime and the standard library are compiled once for all of them.
- The units an edit replaces stay in the store until a collection takes them out, so an edit undone before then finds them.
- A program deleted, or built with other options, leaves what it was made from in the store until a collection. Alternating `neojac build main.jac -o main` and `neojac build main.jac -o main --release` compiles each of the two once, while no collection runs between them.

## Builds running at once

Builds share the store, and no command holds a lock on it for the time it runs: a thing in `content/` is never replaced, so it is read and written with no lock at all.

- **Collections and commands.** A collection holds `collect.lock` alone while it runs. A command holds it shared for the moment it takes to record a name in its own directory of `runs/`, so a command that names a thing while a collection is running waits for that collection to end, and is then sure of keeping what it named.
- **Builds starting at once into an empty store** all succeed: each makes the directories it needs, and every thing is placed whole under its digest.
- **Rust crates.** Builds that compile Rust crates run side by side, in one store. A build claims a crate, or a build script's run, while it makes it (a file of `claims/` it holds a lock on, which the system releases if the build is killed). Another build that needs the same one leaves it and does its other work; with nothing else to do it waits, and says so: `neojac: waiting for the crates another build is compiling`. Then it reads what the first made, or makes it itself if the first failed.
- **A directory `NEOJAC_STORE_DIR` names** may hold other files: neojac adds its tag and its own directories beside them, and neither a collection nor the installer's `--uninstall` touches anything else there ([Install](../start/install.md#uninstalling)).

## When a build has nothing to do

A build also records what it read, in the project's `.jac/build/` ([Projects](projects.md)), one record for each output. The next build of that output has nothing to do, and does not touch the output, when all of these are as they were:

- the compiler: the same neojac executable, by whatever name it was run, with the same toolchain (what it carries, or what `NEOJAC_CARRIED` names);
- the command line: the same arguments, with the paths in it made absolute;
- the output: as the last build left it;
- every file the build read: each module, annex, `jac.toml`, C source and header, package declaration;
- every path the build looked for and did not find: a platform variant (`main.linux.jac`) or an annex that did not exist then makes the build stale once it does;
- every directory it scanned for annex parts (`main.<part>.impl.jac`): a new part makes it stale;
- every environment variable it read: changed, set where it was unset (even to an empty value), or unset. For a family of variables read by prefix, a new member counts too. The record keeps a digest, never a value;
- the project's wiring: its `archwire.jac` judged whole and found right, with nothing of it changed since ([below](#the-archwires-record)).

A file the build never looked for (notes, the program it wrote, `.jac/`) changes nothing, whatever it does to the directory's time. A build with `--emit-ir` or `--verify-reuse` always runs.

When a build does run, it compiles only the modules whose code changed, and links. A module rewritten with the same content compiles nothing.

### The archwire's record

Every command judges the project's `archwire.jac` whole: every file under it, whichever program the command was run for ([What a command judges](../language/modules-wiring.md#what-a-command-judges)). That judgment is of the project and not of a program, so it is made once and recorded once, in `.jac/build/` beside the builds' records. It stands while these are as they were:

- the compiler, `archwire.jac` and `jac.toml`;
- the wiring of every Jac module under it: the imports it writes, its `__all__`, and which of the names wired into it it spells;
- what its own engine read of every Python, JavaScript and TypeScript file under it: its imports and the names it gives;
- every file of a crate or a C module `jac.toml` holds;
- which source files and folders each of its directories holds.

So an edit is judged for what it changes:

| An edit | What the next command does |
|---|---|
| A function's body, a comment, a file that is no source | Nothing for the archwire. A program that loads the module is built, with no judging; any other is up to date |
| An import, a wired name no longer spelled, a file added or removed, `archwire.jac` itself | Judges the archwire once, whichever program it was run for. A program that reads nothing of what changed is then up to date, and its build does nothing more |
| Something that breaks the wiring | Every command reports it, for every program, until it is mended |

`neojac check` reads the same record: a check of a program whose project's wiring stands judges none of it again.

Commands started together on a project whose wiring changed judge it once between them: the first judges, and the others wait for what it finds, their status line saying so. `neojac test`, which builds its test modules together, pays for one judgment and not one for each.

## Modules taken from an earlier build

A plain build keeps, beside each module's compiled units, a record of the module: its objects, by their names in the store, the functions other modules may take copies of to inline, and what it refers to. The next build of a program that holds the module takes it from the record, as it is, and generates no code for it. It does when all of these are as they were:

- the module's own source, annexes included;
- what the modules it can see declare: their text but for the bodies of their functions. A module of the project sees every module of the program; a module neojac carries (the runtime, the standard library, a standard plugin) sees the modules it imports, and theirs. An edit inside a function's body changes this for no module; a new function, parameter, field, global or import does for every module that sees the edited one;
- what the bodies of the functions its code refers to decide for their callers, which the compiler works out for every function: whether it can raise, what it borrows, what it needs of the place it runs. An edit that changes that for one function has the modules that refer to it generated again, and no others;
- the facts of what it can see: the platform and the build's options, the layouts of the classes of those modules, which of them start when;
- what the module's code holds of the build that no source of it says: an app's plan, which the archwire and `jac.toml` make (the spaces it runs, the pages it serves and at what base, its profiles' arrangements, its settings, where it keeps its data), is in the code of the runtime's module that reads it. A change to the plan, moving the project elsewhere among them, has that module generated again;
- the compiler;
- what the module's code saw of each module whose functions it calls: those of that module's functions small enough to take a copy of. An edit to a large function there changes nothing here. An edit that changes a small one, or makes a large one small, has every module that calls into that module generated again.

A record a build takes is left as it is: which records a program's functions were found to agree with is kept once for the program, beside them, so a build that takes the runtime's modules writes nothing of them.

So an edit inside one function's body generates code for that module, and for the modules that could have taken a copy of what changed. Anything else that is edited generates the program's code again; what that code compiles to is still taken from the store, unit by unit, wherever it is the same.

The program's own unit (what is the whole program's: its classes' numbers, how a virtual call picks its method) is kept the same way, under the program's facts, what each module lets others copy, and the names and sizes of what the unit holds; a build that finds it neither generates copies for it nor compiles it.

A plain build, and a check, also keep what the ownership check found of each module, beside its record, with what each function's own body writes and calls. The next build does not check a module's ownership again when the module's source and what every module declares are as they were, the check reported nothing of it, and each edited function reaches what it did: the fields it and everything it calls may write. A call added to a function that writes nothing new changes that for no one. An edit that does change it has the modules whose check read the edited module checked again, and a module that is generated is always checked, since generating its code reads what the check finds. Whether each function can raise is kept the same way, with what it calls: after an edit only the edited module's bodies are read again, and the rest is worked out from what was kept. The answer for the whole program, which every function's own depends on, is kept once for the program, and stands while no function's calls changed.

A `--release` build, and one under the `nogc` memory profile, compile the program as a whole and take no module from a record.

A build that takes modules from records makes the same program as one that takes none. `--verify-reuse` checks that on a build: it works out which modules the build would take, generates every module's code all the same, and compares each of those records with what the code generated now comes to. It fails, naming the modules, when one differs:

```text
neojac: what the store holds of m3 is not what the sources make now: 1 of the 23 modules a build would take from it
```

That is a defect in neojac (a record kept under too little of what it was made from), or a store that something else wrote to. The build after it takes nothing stale: the check leaves the records it made.

Apps follow the same rule, step by step: a space is compiled again only when something its compile read changed, bundled again only when a file its bundler read changed or a path it looked for appeared, and the program rebuilt only when its sources changed ([Building apps](../apps/building.md)).

## The same bytes

A plain build of the same sources to the same output path writes the same bytes from an empty store and from a full one. A plain build's program names the store where it runs with a library there (its Rust modules' library), and on macOS its debug map names the store's object files by where they are on the machine that built it; a `--release` build is linked with neither, so it is the same bytes wherever it is built ([build](build.md#--release)).

## What goes wrong

| Message | Cause |
|---|---|
| `waiting for the crates another build is compiling` | Not an error: another build in this store is compiling Rust crates this one needs, and this one reads them once they are made |
| `cannot take the lock of the store <dir>` | The store's `collect.lock` cannot be opened or locked: check the directory's permissions, and that its file system takes locks |
| `cannot collect the store <dir>` | `neojac store collect` could not take the store alone |
| `it takes collect or nothing, not '<word>'` | `neojac store` was given a word that is not `collect` |
