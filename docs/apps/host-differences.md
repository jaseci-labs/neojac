---
description: Where the language differs by host, by design - CPython's int, printing and containers in a cpython space; JavaScript's numbers, strings and dicts in node, browser and hermes spaces; classes in a code body; File in a page; and ownership erased on every host but native and wasm.
keywords: differs by host, host differences
---
# Where the language differs by host

These are the differences by design. Anything else a program does differently on another host is a
defect.

| Host | Differs from native code |
|---|---|
| `cpython` | An `int` is Python's, with no limit ([Numbers](../language/numbers.md)) |
| `cpython` | A generator, a coroutine and an async generator print as CPython's own, naming the function and its address (`<generator object count_to at 0x1206c4d40>`); natively `<generator object>` |
| `cpython` | A dict whose keys change under a loop over it, its size the same, is found out by CPython's rule. Natively, removing any key but the newest leaves a hole the loop stops at: its next step raises `RuntimeError: dictionary keys changed during iteration`, and removing the newest key and adding another walks on. CPython walks on past some such changes and raises at the end of others: in `{"a": 1, "b": 2, "c": 3}`, removing `"b"` and adding `"z"` when the loop is at `"a"` raises natively and walks `a, c, z` on cpython. A change of size raises `dictionary changed size during iteration` on both |
| `cpython` | An `any` holding a list, dict or set taken as a typed one (`list[int]`) is the same container whenever no item has to change; natively it is always a new one |
| `cpython` | `b"%x" % 17` gives `b"11"`. A `bytes` or `bytearray` format uses CPython's conversion rules and returns the same kind of buffer |
| `cpython` | Concatenating lists with different item types gives a new `list[any]`. The items keep their types and identities. [Extending a list in place](../language/types-any.md) still checks its item type |
| `cpython` | `list[int]` is CPython's alias of `list`, so `type([1]) is list[int]` is `False`; natively `True` |
| `cpython` | An `assert`'s message may be any object, as Python's may: `assert ok, (n, "small")` raises `AssertionError` with the tuple. Natively the message is a `str` (E1001) |
| `cpython` | `del` of a module's own global, function or imported name deletes it, as Python's `del` does ([Variables](../language/variables.md#del)); natively it is E0083 |
| `cpython`, `node`, `browser`, `hermes` | A class declared in a code body (a function, a method, a `with entry` block) is made where its statement runs, a new class each time, as Python makes one ([A class in a code body](../interop/python-classes.md#a-class-in-a-code-body)); natively it is E5176, and a class is declared at a module's top level. In a cpython space its methods may read the body's names, as Python's closure does. A JavaScript host accepts a local base of type `any` but refuses a method or field that captures a local (E5177) |
| `node`, `browser`, `hermes` | A dict whose keys change under a loop over it, its size the same, is walked as JavaScript walks a `Map`: on, past a removed key and through an added one, where native code raises `dictionary keys changed during iteration` for a key removed from the middle. A change of size raises `dictionary changed size during iteration`, as on every host |
| `node`, `browser`, `hermes` | A whole float held in an `any` is an int: `a: any = 2.0` prints `2`, `-0.0` prints `0`, and `[1, "two", 3.0]` of anys prints `[1, 'two', 3]`. A `float`-typed value prints as natively (`2.0`) |
| `node`, `browser`, `hermes` | An `int` is a JavaScript number ([Numbers](../language/numbers.md)) |
| `node`, `browser`, `hermes` | What `math` asks the C library for natively (`sin`, `exp`, `log`, `pow` and the like) is JavaScript's own there, and a result may differ from native code's in its last digit. `sqrt`, the functions of a float's bits (`frexp`, `nextafter`, `ulp`), `fsum`, `hypot` and the integer functions give the same |
| `node`, `browser`, `hermes` | A `str` is JavaScript's UTF-16 text, which cannot hold a surrogate pair apart: a str literal that holds one, `"\ud83d\udc4d"`, two code points natively and on cpython as in Python, is refused (E5221), and two surrogates joined as the program runs (`chr(0xd83d) + chr(0xdc4d)`) are the one character they stand for, `"\U0001f44d"`, of length 1 ([Strings](../language/strings.md#str)). A lone surrogate is held as on every host: its `repr` escapes it (`'\ud83d'`), and encoding it raises `UnicodeEncodeError` but under `surrogatepass`. `neojac port` marks a Python literal containing two such code points as unresolved in a [draft](../toolchain/port.md) (E4005). It writes a lone surrogate with its escape |
| `browser`, `hermes` | A `File` holds what the page has, and is sent when a call carries it: `File(source)` takes a `Blob` or bytes, and `read()` is awaited ([Files](files.md#in-a-page)) |
| Every host but native and wasm | Owners, borrows and memory regions are checked, then erased: values are freed by the host's own collector, `region_of` gives `None`, and on a JavaScript host `__del__` never runs ([Memory](../language/memory.md), [Memory regions](../language/memory-regions.md)) |
