---
description: The store - where neojac keeps what it compiles, fetches and writes out of itself, what holds each thing there and collecting what nothing holds, NEOJAC_STORE_DIR, neojac store, a project's .jac/roots and .jac/state, units and what a unit reads of another, build --explain and check --explain, build --carried and what a release carries made, builds running at once, and exactly when a build or a unit is made again.
keywords: store, neojac store, store collect, collect, NEOJAC_STORE_DIR, CACHEDIR.TAG, roots, .jac/roots, .jac/state, carried, build --carried, unit, units, entry, wave, --explain, explain, up to date, incremental build, rebuild, build cache, cache
---
# The store

A build makes a program unit by unit, a unit being a module, or the modules that import each other, and keeps what it made in the store: one directory of yours, shared by every project, every working tree and every neojac you run. A rebuild makes again only the units an edit changed and the units that read something of them that changed, and a build with nothing changed does nothing at all.

```sh
neojac build main.jac -o main     # makes main.jac, what it imports, and takes the runtime's units
neojac build main.jac -o main     # nothing changed: does nothing
```

On a terminal the second build says so:

```text
✓ main is up to date
```

A release of neojac carries its runtime's units made, and writes them into the store the first time it builds, checks or reads TypeScript, so the first build of a program makes the program's own units and takes the runtime's ([below](#what-a-release-carries-made)). Every later build, of any program, finds in the store what an earlier one made. `--explain` says, unit by unit, what a build made, what it took, and why ([below](#what---explain-says)).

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
| `actions/` | A record for each thing neojac made or fetched: what was made, by its digest and size, for the inputs it was made of; for a unit, its entries ([below](#a-units-entry)). The next command that needs the same thing finds the record and takes what it names |
| `carried/<id>/` | What a neojac carries, written out a part at a time ([below](#what-neojac-writes-out-of-itself)) |
| `names/<id>/` | Links to a neojac under the names other tools start it by ([below](#what-neojac-writes-out-of-itself)) |
| `holders/` | Each file that holds things in the store while it stands as it was: each neojac, with the digest of its file and of the code it runs, computed once for each executable; and each program built with a path into the store ([below](#what-holds-a-thing)) |
| `projects/` | The path of each project whose commands hold things here, so a collection can tell one that is gone |
| `kept/` | What holds things for you rather than for a project: the browser `neojac browse` drives, each agent fetched from the registry, the JDK an Android build fetched, and what the last successful run of each command run outside a project used or made |
| `runs/` | A directory for each command running now: a lock it holds, what it has named in the store, and its scratch. It is removed as the command ends |
| `claims/` | An empty file for each Rust crate and build script's run being made, and for each project whose wiring is being judged, which the command doing it holds a lock on ([below](#builds-running-at-once)) |
| `collect.lock` | The lock a collection holds alone ([below](#builds-running-at-once)) |
| `user/` | What changes over time and so has no digest: the Android SDK `sdkmanager` keeps ([Expo](../apps/ui-bindings.md#expo)), the agents' registry as last fetched. A collection never touches it |

An action's record is found by its inputs, and never by where a project stands. Another working tree of a project, a copy of it, or a CI runner with the same store, makes nothing that is there already.

What is kept this way:

- each unit's entries, and each part of a unit's code compiled for a target ([below](#how-a-build-decides-what-to-make-again)); each C file, each C module's interface, each Rust crate, and the shared library a plain build links a program's Rust modules into ([build](build.md#--release));
- what a build learned of Python packages' and npm packages' types, and what each of a project's files in another language imports, read once by its own language's engine;
- what neojac fetched: a target's Rust standard library and what it compiled of it ([Rust](../interop/rust.md)), the TypeScript it reads npm types and a project's TypeScript with, for a neojac that carries none, the browser `neojac browse` drives ([browse](browse.md#the-browser)), an agent from the registry, a JDK for an Android build, and another platform's neojac ([build](build.md#--target-building-for-another-platform)).

A part of a unit's code is kept under a hash of the code that compiles it (LLVM, and neojac's use of it), the target and the part's own code, so a part that no edit changed is never compiled twice, by any build of neojac with that code generator. A C file is kept under the Clang that compiles it, its command line and every file it read, so it is compiled once for every copy of a project, every install of the same release, and every neojac with the same Clang. In a project, a program's C files are looked up together first: when no file any of them read has another size or time than at the last build, each one's object is the one that build found.

A Rust crate is kept under the rustc that compiles it, its command line and every file it read, each named by what it holds: the standard library's crates by where they are in the toolchain, not by where the toolchain is. Two neojacs with the same Rust toolchain, in two checkouts or two installs, compile a crate once.

### What a project keeps

What a tool writes again and again as a project is worked on is not a thing with a digest, so it is the project's, in its `.jac/` ([Projects](projects.md#what-neojac-writes)):

| In the project | What it is |
|---|---|
| `.jac/roots/` | One file for each output a command made (a build's program, a check's program, the language server's programs, an `emit-js` or `emit-py` directory, a virtual environment), and one for the last successful run of each other command, naming what of the store it used or made ([below](#what-holds-a-thing)) |
| `.jac/state/` | What a tool keeps and changes over time: rustc's incremental directories, cargo's plans, each build script's output directory (its `OUT_DIR`), what a build recorded of the project's Rust modules and C files, the units' plan (`units/`, [below](#a-units-entry)), and the language server's index (`index/`, [lsp](lsp.md#which-program-a-file-is-checked-in)) |
| `.jac/build/` | The record of what each build read ([below](#when-a-build-has-nothing-to-do)) |

A build script's output directory is one for each crate it builds, as cargo keeps one: the next run's directory replaces it only once that run succeeded, so a script that fails leaves the project as it was.

### What neojac writes out of itself

A release of neojac is one file, which carries its runtime, its toolchain and its documentation inside itself, compressed ([What one download contains](../start/index.md#what-one-download-contains)). neojac reads Clang's headers from there as it compiles. Everything else is opened as a file by something that takes a path (the linker, `rustc`, CPython, Node, an editor that goes to a definition in the runtime), so neojac writes it out the first time it is needed, a part at a time, and reads it there from then on. It never writes beside its own executable, so a release may be installed read-only.

| In the store | What it is |
|---|---|
| `carried/<id>/` | The parts written out, laid out as they are named inside neojac: `rt/`, `lib/targets/<target>/`, `lib/cpython/lib/`, `lib/rust/`, `docs/`. `<id>` names everything a neojac carries, so each release has its own, and two installs of one release share it |
| `names/<id>/` | Links to neojac under the names other tools start it by: `rustc`, `cargo`, `rustdoc`, each target's C compiler and archiver, which a crate's build script runs, and `python3.15` and `node`, each in a directory of its own, which a virtual environment, an npm script and `process.execPath` name. Started by one of those names, neojac is that tool. On Windows each is a small launcher in place of a link (`python\python.exe` for Python), which carries the path of the neojac that made it and the directory `NEOJAC_CARRIED` named for it, so it runs that neojac in any environment |

For a neojac built from source alone, CPython and Node are each linked of the archives of its checkout, the first time it needs them, as the shared library neojac loads into its own process and a program using Python or npm links; it says `building this neojac's CPython`. The library is kept as any made thing is, and held by that neojac. A release carries both already linked ([below](#what-a-release-carries-made)) and links nothing.

Another platform's neojac of the same release is fetched the first time a build for that platform needs what only that one carries: its C libraries, its CPython, its Node ([build](build.md#--target-building-for-another-platform)). It is checked against the release's checksum, kept as any fetched thing is, and read as neojac reads itself, its parts written out under `carried/` too.

- A part is written under a name of its own and renamed into place whole, so two commands that need the same part at once both find it complete.
- Nothing here is ever out of date: a part is named by the neojac that carries it, and a library neojac linked of its parts by the neojac and the parts it was linked of. Delete any of it, or all of it, and the next neojac command that needs a part writes it out again. Until one does, what reads a part by its path without neojac finds it gone: a program a plain build linked with Python, which reads the standard library there ([Python](../interop/python.md#what-a-program-using-python-carries)), and a virtual environment's `python` started by itself.
- A neojac built from source carries nothing: it reads the directory [`NEOJAC_CARRIED`](../reference/environment.md) names, where it stands, and writes no `carried/`. Its names are made in `names/` all the same.

### What a release carries made

A release is built with its runtime's units already made for its platform, and carries them as a store of their own. The first time a neojac builds, checks or reads TypeScript with a store, it writes that store into yours, once, and holds what it wrote while it stands as it was ([What holds a thing](#what-holds-a-thing)): it is copied in, not read where it is, so that every lookup is one lookup in one store.

| Carried | What it is |
|---|---|
| `lib/store/` | The units of every module of the runtime, the standard library, stdjac and the standard plugins that a program on the platform can import, each with its entry and its compiled parts ([below](#a-units-entry)), made for the platform, managed memory and the platform's baseline processor; and the TypeScript neojac reads npm types and a project's TypeScript with, so a first check needs no network for it |
| `lib/hosts/<platform>/` | CPython and Node, each as one shared library with what Jac code reaches it through (`libneojac-python`, `libneojac-node`; on Windows `neojac-python.dll` and `libnode.dll`, each with its import library). neojac loads each into its own process to be `neojac python`, `neojac node`, `neojac npm` and `neojac npx` and to do its own work with packages, and a program that uses Python or npm links the same library and has a copy beside it. The release's build links them, on every platform, so nothing is linked on your machine and a release carries none of the archives they are made of |
| `lib/held/<package>.<space>/` | The pages a package neojac carries serves of its own (stdjac's sign-in pages), compiled to JavaScript, so an app's build compiles none of them |

- **A unit of the runtime is taken as any unit is** ([below](#how-a-build-decides-what-to-make-again)): by its key, which is the compiler, the build's settings and the unit's own files, and by what it read of other units. A program's own modules are not among what a module of the runtime reads, so a program's classes, and its overrides of the runtime's methods, change none of the runtime's units, and the first build of a program makes its own units alone.
- **A unit is named by the compiler that made it, and a compiler by the code it runs**, not by its file: the same neojac before what it carries is sealed into it, after, and signed, is one compiler. So a release finds the units its own build made.
- **A build whose settings are not those** (`--lib`, `--monitor`, `--cpu`, `--memory rc`, another `--target`) makes the runtime's units the first time it needs them, and keeps them in the store for every later build with those settings. `neojac build --carried` makes them ahead of that, for the settings it is given, and builds no program:

```sh
neojac build --carried --target linux-aarch64
```

It takes `--target`, `--cpu`, `--memory`, `--monitor` and `--explain`, and nothing else. It is how a release's own build makes what the release carries: into an empty store, which the release then carries.

A neojac built from source reads what it carries from the directory [`NEOJAC_CARRIED`](../reference/environment.md) names: `lib/store/` there is written into the store as a release's is, and its units are taken only by the compiler that made them. The pages of `lib/held/` and the libraries of `lib/hosts/` are taken by the neojac they were made for alone.

## How a build decides what to make again

### Units

A program's modules are grouped into units: each module is a unit of its own, except that modules that import each other, directly or through others, are one unit together. A module imports, for this, what its source imports and what the compiler makes it depend on without an import in the source: the runtime's own modules, which every module's code calls into, so the runtime's innermost modules, which call into each other that way, are one unit. A unit is named by its modules' keys joined with `+`. The runtime's and the standard library's modules are units like a program's.

A build makes a program in three steps:

1. **The declaration phase, over the whole program.** Every module is loaded and its declarations settled: names, imports, classes, the signatures of functions. This runs on every build, and is what the rest decides by.
2. **The units, in waves.** Each unit is either taken from the store, as an earlier build made it, or made: its bodies checked (types, ownership, what each function can raise and what it needs of the place it runs, the lint rules) and its code generated. A unit that is taken is read only as far as its declarations: an annex that holds nothing but the bodies of its module's functions is not even read, when no file of the module changed since the project's last build.
3. **The program's step.** What is the whole program's (its kernels, that the place it runs provides what its functions need, its walkers' plans, the order its modules start in, its entry) is worked out and made into the program's own unit, which the build makes every time.

A unit's code is compiled in parts: its module's code, split into numbered parts when it is large (`shapes`, or `shapes.0`, `shapes.1`, ...), and its source positions, the files, lines and columns its tracebacks print, in a part of their own that holds no code (`shapes@positions`). Each part is compiled once and found in the store from then on, wherever its code is the same.

### A unit's entry

A unit made is kept in the store as an entry, under the unit's key: a digest of the compiler, the build's settings (the platform, the processor, the memory profile, `--monitor`, `--lib`, `--release`), and, for each of its modules, its files' content and the modules its imports resolve to. The entry holds:

- **what the unit read of other units**, each read with the fingerprint it had then ([below](#what-a-unit-reads-of-another));
- **its facts**: what its analysis decided that other units read (its summaries, [below](#what-a-unit-reads-of-another)), and which of its modules' files hold only bodies;
- **what it reported**: its warnings, with their places named from the project's top or the runtime's, which a build that takes the unit reports again;
- **its objects**, each part's by its digest and size;
- **the fingerprint of each summary it defines**, which another unit's read is compared with.

A unit is made again only when its own source, the settings or something it read changed:

- **its own source or the settings changed**: its key is new, and no entry has it;
- **something it read changed**: an entry has the key, but a read it recorded has another fingerprint now.

Each key keeps up to eight entries, the newest first, each for what it read: a unit whose module is edited back and forth, or that is built beside another version of what it imports, finds the entry made for that. A project's plan, in its `.jac/state/units/`, keeps the settings of its last build, the last eight entries each unit of the project was made into, and which files of each module hold only bodies.

### What a unit reads of another

A unit's code and its analysis read other units through what they declare and decide, and each read is recorded, with its fingerprint, as one of these:

| A read of | Its fingerprint, which a change to it changes |
|---|---|
| A declaration | A function's signature with its parameters' and result's types; a class's declaration with its fields' types and its ancestors, but not its methods' bodies; a global's declaration with its type; that an enum's member exists; that a name is not declared at all. The text is taken word by word, so a line moved or a layout changed is no change |
| A name of a module | What one name of a module is: the item it names, an alias with what it names, or nothing. A star import, a set of overloads and a name looked up among the builtins read all of a module's names at once |
| A value | An enum's members in their order, for a loop over the enum or `members()`; a member's written value |
| A summary | What a function's body decides for its callers: what its check found (whether it is a generator, borrows, mutates `self`), what it owns and writes, whether it can raise, what it needs of the place it runs; whether a global's value is inert; whether a module starts on its first use. A body edit that leaves these as they were changes no reader |
| What a function shares | What a parallel loop may share with it, and what `@reads` allows ([Parallel loops](../language/flow-for.md#what-the-body-may-touch)) |
| Who derives from a class | The classes that derive from it, or every class of a kind, for `visit ... by`, a walker's `report`, `callable()`, an attribute looked up as the program runs, and a call dispatched among them |
| How a class is counted | Its reference-counting facts |
| A file read at compile time | Its content; an app's plan, which the archwire and `jac.toml` make, is one |
| A body | The body of a function a unit copies or runs: a generic function or class it makes an instance of, an `@inline` function it calls, a `comptime` function it runs as it compiles |

So an edit inside one function's body makes that function's unit again, and no other unit, unless the edit changes what the body decides for its callers, or the function is one another unit copies or runs (a generic one, an `@inline` one, a `comptime` one). A function added that nothing reads makes its own unit alone. A field added to a class makes the units that read the class.

A generic function's instance, and an `@inline` function, are copied into each unit that uses them, and their reads are that unit's. A function whose check asks a question of the whole program (`subclasses()`, `noted()`, `holds()`), and a kernel, are the program's, so the unit that holds one is made on every build.

### Waves

A unit cannot be judged against a summary whose unit is being made: what it read may change. So the units are made in waves. The first wave is every unit whose key is new or whose reads moved; a unit that read a summary of a unit in that wave, and read nothing else that moved, waits; a unit to be made that imports a unit that waits is made after it. When a wave is made, each waiting unit is judged again against the summaries it made: it is taken if none of what it read moved, and is in the next wave otherwise. An edit inside a body that changes what the function can raise is so made in two waves: its own unit, then its callers' units, those whose read of it moved.

### What makes every unit

A build that cannot keep a unit's analysis apart from the rest makes every unit, and keeps no entries: its parts are still found in the store wherever their code is the same.

- **`--release`**, which optimizes the whole program ([build](build.md#--release));
- **a memory contract** judged over the whole program: `--memory nogc`, or `jac.toml`'s `[memory] enforce` ([Memory](../language/memory.md));
- **a program not built apart**: a bare program, one for WASI or for UEFI;
- **a space that is not native** (JavaScript, CPython);
- **`--emit-ir`**, which writes the whole program's IR.

### Check, build and the editor

`neojac check` decides as a build does and keeps what it made as entries in the store, so a check after a build takes what the build made, and the language server, which keeps entries the same way, takes what both made ([lsp](lsp.md#how-an-edit-is-checked)). A check's entry holds no code, so a build makes again a unit only a check made. A check of a main module reads that module's tests, which a build does not, so the unit of the main module is the check's own.

A unit taken from the store reports again what it reported when it was made, so a warning is shown by every build that takes it, as by the one that made it.

## What `--explain` says

`neojac build --explain` and `neojac check --explain` end by printing, on stdout, what was made and why, one line each. First, sorted, a line for each thing of C or Rust the build made or found in the store ([below](#c-and-rust-in-the-report)); then the units:

| Line | Says |
|---|---|
| `unit <unit> took here` | The unit was taken from an entry this project's builds made |
| `unit <unit> took elsewhere` | From an entry another project, or another working tree of this one, made |
| `unit <unit> took carried` | From an entry this neojac carries ([above](#what-a-release-carries-made)) |
| `unit <unit> made <wave>: <cause>` | The unit was made, in that wave, for that cause (below) |
| `part <part> compiled` | Under a unit made: a part of its code that the store did not hold, compiled now |
| `part <part> found` | A part of its code that the store held already |
| `program made` | The program's own unit, with its parts under it |
| `oversized <part> <instructions> <function> <instructions>` | A part one function keeps larger than a part is meant to be: the part's size, and the function's |
| `units <units> made <made> waves <waves>` | How many units the program has, how many were made, in how many waves |
| `unchanged <out>` | The build had nothing to do ([below](#when-a-build-has-nothing-to-do)), and printed nothing else |

A check prints no `part` line: it compiles no Jac. A unit is made for one of these causes:

| Cause | What it means |
|---|---|
| `no entry` | The store holds nothing for the unit's key: it was never made with these files and settings |
| `file <path> changed`, `added` or `removed` | A file of the unit is not what it was at the project's last build |
| `settings changed` | The build's settings are not those of the project's last build |
| `read <item> <aspect> <was> <now>` | What the unit read of another unit moved: the item, the aspect of it read (`decl`, `name`, `names`, `value`, `sum`, `share`, `subs`, `rc`, `input`, `body`), and the first digits of the fingerprint it had and has now |
| `entry lacks <digest>` | The entry names content the store no longer holds whole ([Nothing taken on trust](#nothing-taken-on-trust)) |
| `entry from a check` | The entry was made by a check or the language server, and holds no code |
| `holds a kernel`, `holds a function that asks the whole program` | The unit holds what is made on every build ([above](#what-a-unit-reads-of-another)) |
| Why the program is made whole | `a --release build optimizes the whole program`, `the memory contract is judged over the whole program`, `this program is analysed whole: it is bare, not native, or not managed`, `a space that runs on <host> is made whole`, `the program's IR is written whole` |

### C and Rust in the report

Each thing of another language a build makes through the store, or finds there, is one line, `<what> <name> <made>` or `<what> <name> found`, before the units' lines and sorted, so that compiles finishing in another order print the same report. A thing looked up twice in one build is one line, made if either lookup made it. A program of C or Rust alone, which has no units, prints these lines alone, or `unchanged <out>` when it is up to date.

| Line | What it is |
|---|---|
| `c <module>/<file> compiled` | A C or C++ source of a C module, or one neojac writes for it |
| `source <module>/<file> made` | The C neojac writes for a C module (`neojac-inline.c`) |
| `interface <module> read` | What Clang or rustdoc reads of a C module, a Rust module, or of the C++ standard library (`libcxx`) |
| `uses <module>/<file>:<platform> read` | What Clang reads of what a C file of the project uses of the others |
| `host <file> linked` | The CPython or Node neojac links for a program |
| `std <target> compiled` | Rust's standard library for a target |
| `crate <package> compiled` | A crate; `<package>.build` is its build script, `<package>.<name>` a program or another target of it, `<package>@host` the crate compiled for this machine, for a build script or a procedural macro |
| `script <package> ran` | What its build script wrote |
| `rust <module> planned` | A Rust module that cargo planned; `found` where it stands as its last build left it |
| `archive <module> made` | The archive a Rust module is linked from; `archive std`, its standard library's |
| `library <file> linked` | The shared library a plain build's Rust is ([build](build.md#--release)) |

Each is `found` in place of the verb when the store held it already.

### An edit, and what it reports

What a build makes, for a program of four modules: `shapes.jac` declares `obj Point { has x: int = 1; }` and `def scale(n: int) -> int`, `uses.jac` reads `Point`'s field in `def shown(p: Point) -> int`, `far.jac` calls `scale` in `def grown(n: int) -> int { return scale(n) + 1; }`, and `main.jac` prints `shown(Point())` and `grown(2)`.

```sh
neojac build main.jac -o main
# far.jac: return scale(n) + 2;
neojac build main.jac -o main --explain
```

The body of `grown` changed, and nothing it decides for its callers did, so the second build makes `far` alone, and takes the other units of the program and the runtime's. Among the runtime's lines (`unit rt.<module> took carried`, for a neojac that carries them) it prints:

```text
...
unit shapes took here
unit uses took here
unit far made 1: file far.jac changed
part far compiled
part far@positions found
unit main took here
program made
...
```

It ends with `units <units> made 1 waves 1`. The edit moved no line, so `far`'s positions are found; a line added above `grown` would have compiled `far@positions` alone, and found `far`'s code. Undoing the edit makes nothing: `unit far took here`, from the entry the first build made.

Adding a field to `Point` (`has x: int = 1, y: int = 2;`) makes `shapes` for its file, and the units that read `Point`, each for what it read: `unit uses made 1: read shapes.Point decl <was> <now>`, and `main`, which makes a `Point`. `far` reads only `scale`, and is taken.

## What an edit compiles again

- An edit makes again the units it changed and the units whose reads of them moved ([above](#what-a-unit-reads-of-another)), and the program's own unit; of what those make, it compiles only the parts whose code changed.
- A plain build copies into a unit only what is made for its use: a generic function's or class's instance, a function specialized for the compile-time arguments the unit gives it, and an `@inline` function ([build](build.md#--release)). So an edit to a function's body compiles no other unit's code unless the function is one of those. A `--release` build also copies functions small enough to inline.
- A unit's source positions are a part of their own. A line added above a function compiles that part again, and none of the unit's code: every part of code is found in the store. A traceback prints the path the build was given for the file, as before.
- An enum's members are read through the enum's own unit, so a member added or a `str` member's text edited compiles no reader's code; a written member of an `int` enum is a constant in its reader, and an edit to its value makes its readers again.
- A plain build's unit of a module is the same in every program that imports the module, so one program's build takes what another's made: the runtime and the standard library are made once for all of them.
- The units an edit replaces stay in the store until a collection takes them out, so an edit undone before then finds them.
- A program deleted, or built with other options, leaves what it was made from in the store until a collection. Alternating `neojac build main.jac -o main` and `neojac build main.jac -o main --release` compiles each of the two once, while no collection runs between them.

Apps follow the same rule, step by step: a space is compiled again only when something its compile read changed, bundled again only when a file its bundler read changed or a path it looked for appeared, and the program rebuilt only when its sources changed ([Building apps](../apps/building.md)).

## What holds a thing

A thing in the store is kept while something holds it, and by nothing else:

- **A project's latest builds and checks, and the last successful run of each other command in it.** When a command succeeds in a project, it writes one file in the project's `.jac/roots/`, named by what it made (`build <out>`, `build --carried`, `check <program>`, `editor` for the language server's programs) or, for any other command, by the command alone, naming everything of the store it took or made. It replaces the file the last such command wrote, whichever neojac ran it: a `--release` build of `-o main` replaces what a plain build of `-o main` held, and the TypeScript a `neojac port` fetched is held by the project's file for `port`, which the next `port` there replaces. A command that fails leaves the last one's file as it was.
- **You.** The browser `neojac browse` drives, each agent fetched from the registry and the JDK an Android build fetched are held in `kept/`, for whichever project uses them; removing an agent lets it go. So is what the last successful run of each command outside a project used or made.
- **A neojac that stands as it was.** Each neojac holds what it wrote out of itself (`carried/<id>/`), its `names/<id>/`, the store it carries, which it wrote into yours, and the CPython and Node it linked of its parts. Replaced (by `neojac update`, or an install over it) or deleted, it holds nothing.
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
- A collection can run while builds and other commands do. It takes nothing from under them: it keeps everything a running command has named, and a command names a thing before it looks for it or makes it.
- A thing that a build needs and a collection took out is made again by that build, or fetched again.

A neojac run for the first time (a new release, or one built again) starts a collection by itself where the store holds anything that is not its own: another neojac's, a project's, a program's or yours. It runs in the background, apart from the command's own work, which waits for none of it. That is the only collection that happens without `neojac store collect`: between collections the store keeps what builds left behind, and each new neojac's first run takes out what nothing holds any more.

Deleting the whole store when no command is running is safe too: the next command makes it again, and compiles everything once more. A program that reads from the store (above) does not start until it is built again.

### Nothing taken on trust

- **A thing is whole or not there.** It is written under a name of the command's own, written through to the disk, and only then renamed into place, so a machine that stops keeps a thing whole or does not have it at all.
- **Its size is checked every time it is taken.** Each thing an action's record names must have the size the record says, and each object a unit's entry names the size the entry says.
- **Its digest is checked the first time a project takes it**, when it is not among what the project's `.jac/roots/` already names. A command that runs for no project checks the size alone. A unit's facts and what it reported are checked against their digests whenever its entry is judged.
- **One that fails either check is taken out and made again.** No build fails for it: a unit whose entry names what the store lost, or holds short, is made again (`entry lacks <digest>`).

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

A file the build never looked for (notes, the program it wrote, `.jac/`) changes nothing, whatever it does to the directory's time. A build with `--emit-ir` always runs. With `--explain`, a build that has nothing to do prints `unchanged <out>`.

When a build does run, it makes only the units whose source or reads changed ([above](#how-a-build-decides-what-to-make-again)), and links. A module rewritten with the same content makes nothing.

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

## The same bytes

A build is a function of its sources: a plain build of the same sources to the same output path writes the same bytes from an empty store as from a store any earlier builds and edits left, whatever units it took and whatever it made. A plain build's program names the store where it runs with a library there (its Rust modules' library), and on macOS its debug map names the store's object files by where they are on the machine that built it; a `--release` build is linked with neither, so it is the same bytes wherever it is built ([build](build.md#--release)).

## What goes wrong

| Message | Cause |
|---|---|
| `waiting for the crates another build is compiling` | Not an error: another build in this store is compiling Rust crates this one needs, and this one reads them once they are made |
| `cannot take the lock of the store <dir>` | The store's `collect.lock` cannot be opened or locked: check the directory's permissions, and that its file system takes locks |
| `cannot collect the store <dir>` | `neojac store collect` could not take the store alone |
| `it takes collect or nothing, not '<word>'` | `neojac store` was given a word that is not `collect` |
| `--carried makes what neojac carries, and takes no program` | `neojac build --carried` was given a program, or `--carried` given to another command |
| `--carried makes units a build takes one by one, and <why>` | `--carried` with a setting that makes the program whole (`--memory nogc`, a target that is not built apart) |
| `cannot write out the store this neojac carries: <why>` | The store a release carries could not be unpacked into the store's scratch: check the disk's space and the store's permissions |
