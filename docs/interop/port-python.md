---
description: What neojac port makes of each Python construct - the Jac it becomes, and what it refuses.
keywords: port python, porting Python, Python to Jac
---
# Porting Python

`neojac port` translates a Python source file into a Jac module that behaves as the file does,
or refuses it ([port](../toolchain/port.md)). This page is the mapping: each Python construct
port translates and the Jac it becomes. It is printed from the table the translation itself
reads (`neojac port --mapping python`).

Every name is `any`, which is what a name in Python is: its operations are resolved as the
program runs, and raise `TypeError` where Python does. An annotation is carried as the Python
object the source names (`skip: _builtins.int = 0`, a class by its name; on a cpython space a
variable of the module by its name, and a string as the string), which `check` reads as
`any` and a cpython space hands Python as written. In a module that postpones its annotations
(`from __future__ import annotations`), each annotation is the source's text, as written
(`int`, `Decimal | None`), which `check` reads as `any` and Python keeps as that text. The port is a program of a cpython space
(outside a project, it is checked on that host), where an int is Python's.
Scaffolding keeps Python's meaning where Jac's would differ: a name the module's code binds is a
`glob` the code assigns, a local a nested function takes is declared at the top of its
function, each unbound until it is bound. A nested function or lambda retains each default
with `:=`. The enclosing scope supplies its value when the function is created, once for each
function, including those created in a loop. A module function holds a nonconstant default
in a variable made where the `def` runs. Generated module variables and imports such as
`import builtins as _builtins;` use fresh names starting with `_` so a wildcard import
does not expose them.

| Python | Jac |
|---|---|
| A module's docstring | The module's docstring |
| `import m`, `import m as n`; in a function; in the module's code (under a `try`, a run-time `if`); under `if TYPE_CHECKING:` | `import m;`, `import m as n;`; in a function, the same import in its body, which binds its names there; in the module's code, `import m as m_; m = m_;`, which binds the module's `glob m` where it runs; under `if TYPE_CHECKING:` at a module's top, nothing (its `else` is the module's code). In a cpython space the names a module's imports and wires bind are its attributes, as Python's module holds them (`dir(m)`, `m.name`). A leading `__lazy_modules__ = ['pkg.mod']` or a tuple of module names becomes a Jac global. Imports of those modules, including named imports through wires, use CPython's lazy imports. Port refuses a computed or reassigned list. Explicit `lazy import m` and `lazy from m import x` become `lazy import m;` and `lazy import from m { x }` in a cpython space. A project wire keeps the same `lazy` modifier. |
| `from m import a, b as c`, `from .m import a`, `from .. import a`; `from m import *` of a module of the project; a re-export: `from .m import a as a`, or a name `__all__` lists | `import from m { a, b as c }`, `import from .m { a }`, `import from .. { a }`; `import from m { ... }` of the names `m`'s `__all__` lists, or else of every name `m` binds that does not begin with `_`. In a project an `include` wire keeps these names available to callers even if the module never reads them. A named re-export becomes `include from .m { a }`. In module code such as a `try`, `import from m { * }` runs in the CPython module namespace. This lets an optional accelerator replace existing definitions at import time. A function can import a sibling module by name and return it, pass it to another function or read its attributes. |
| `x = v` at module level: of a literal before any module code, or bound by the module's code; `x: T` declared only under `if TYPE_CHECKING:` | `glob x: any = v;`; or `glob x: any;`, unbound until `x = v;` in the module's code binds it (a read before is Python's NameError); a name only declared under `if TYPE_CHECKING:` is `glob x: any;`, which the module's code makes (through `globals()`, say) |
| Any other statement at module level | A statement of a `with entry { }`, one for each stretch of the module's code between its defs and classes, where the stretch stands: in a cpython space a module's declarations are made in file order, so a def below code that raises is not made again by a reload |
| `if __name__ == "__main__":` at module level; an `if` whose every test is the platform (`sys.platform == "win32"`, `sys.platform.startswith("linux")`, `os.name == "nt"`, a module's name bound once to one, whether the module is Python or the Jac an earlier port made of it, `not`, `and`, `or`), at module level, in a class body or in code; an `if` whose test joins such a platform test to run-time tests, the platform test guarding the operands after it (`if not (WINDOWS and err.winerror == 6):`, `if POSIX or os.getuid() == 0:`) | `with entry:__main__ { }`; `comptime if target().os == "windows" { }` (`target` from `jaclang.comptime`): at module level, among the declarations for its defs, classes and imports and in the module's code for its statements; in a class body, among the members; a name a def binds under one test and a value under another, a `glob` of the branches that bind the value. A class body's `if` on anything else is the same `if` among the members, of a class Python makes where its statement runs (a cpython space); a class attribute a list display gives, grown only by `x += [...]` under `if`s that do not name it, is one value, `_operator.iadd` of the list and each arm's additions in Python's order. A test that joins a platform test to run-time ones is a `comptime if` on the platform test, each arm's `if` the run-time test as the platform test leaves it there (`if not (WINDOWS and err.winerror == 6): raise` is `comptime if target().os == "windows" { if not (err.winerror == 6) { raise; } } else { raise; }`); a platform test after a run-time operand (`x and WINDOWS`) stays in the run-time test, so nothing Python evaluates is dropped |
| `def f(a, b=1):` with a docstring, at module level or in a function; a `def` in the module's code (under an `if`, in a loop or a `try`); `@d` on a `def` at module level, in a function or in a class, with `@staticmethod` or `@classmethod` among them; `@property` alone, and its `@f.setter` | The docstring, then `def f(a, b=1) -> any { }` (a parameter the source leaves unannotated is written so); a local a nested function takes is declared at the top of the function; in the module's code, `def f(...) { }` where the `def` runs, which binds the module's `glob f`. A module that defines the same name again binds it in source order so an earlier reference keeps the earlier value. `@d` on the `def`, which a cpython space makes where it stands with its decorators applied (a `static def` or a `class def`, with `@_builtins.staticmethod` or `@_builtins.classmethod` where the source has it under another decorator; `@_builtins.property` under another decorator); a field with a `getter` and a `setter`, which a cpython space gives Python as `@property def x(self) -> T` with the field's doc and `@x.setter` |
| `def f(a, /, b, *args, c, d=1, **kw):` | `def f(a, /, b, *args_, c, d=1, **kw) -> any { args: any = tuple(args_); }`: `*args` is a tuple; each parameter is `a: any` in a native program's module; in a file of the runtime a cpython space runs on, where `*args` is Python's tuple as it arrives, `def f(a, /, b, *args, c, d=1, **kw) -> any { }` |
| `class C(B):` with `__init__` binding `self.x`; a method whose first parameter has another name, `def bump(me, k): me.n += k` | `obj C(B) { has x: any; def init(...) { } }`, with an `__eq__` and a `__hash__` of identity when the class defines no `__eq__`, and a `__repr__` that is Python's `super().__repr__()` when it defines none; in a file of the runtime a cpython space runs on (`rt/hosts/py`), where an `obj` is Python's plain class, none of the three it does not define. A class Python makes, in a cpython space, where its statement runs, is written `class C(...) { }`, its annotated names `has` fields and its plain assignments `static has`: one with a base Python makes (an import's class, a builtin class as `_builtins.str`, a call such as `namedtuple(...)`, a glob), with keywords, with an annotation without a value, a method binding an attribute `__init__` does not always bind or deleting an instance attribute, or writing a class attribute its body and bases never bind, or a method reading one the class's code never binds, as a function-made `__init__` or code outside the class binds it (`(_builtins.object)`; a class with no `__init__` of its own has its base's, of the module, and one whose `__init__` calls `Base.__init__(self, ...)` has what that binds too; a class's code is its own and its bases' of the module), the base of a class Python makes, of the module, decorated (`@dataclass`, or a function of the module or of an import), with an `if` in its body on what only the running program knows, or in a function or under the module code's `if`; its `__new__(cls, ...)` is a `static def __new__`, its `super()` Python's `super`. A base's method called with the object, `Base.__init__(self, ...)` or `list.__getitem__(self, i)`, is written as the source has it, the named class's function called with the object (`Base.init(self, ...)`, `_builtins.list.__getitem__(self, i)`), in an `obj` and in a class Python makes; an implicit `super().m(...)` becomes `super.m(...)` and an explicit `super(C, x)` calls `_builtins.super(C, x)`. CPython makes classes with a builtin base or methods that capture the class cell. A method named `init` or `postinit` is a method of that name, `` def `init ``, called as `` x.`init() ``. A method's first parameter is its object whatever the source calls it: `self` in the Jac, `def bump(k) { self.n += k; }`, and a variable of the body named `self` another name (`self_`). CPython supplies the private names of parameters, local variables, methods and attributes in the class and its nested functions (`__x` in `class C` becomes `_C__x`). A nested class stays in its enclosing class body. A string following a field declaration becomes the field's documentation. |
| `x = v`, `x: T = v` (a first binding) | `x: any = v;` |
| `x += v`, and the other augmented assignments | `x += v;` |
| `a, b = v`, `(a, b)`, `return a, b`; `first, *rest = v`, `a, (b, c) = v`; `a = b = v` | `(a, b) = v as any;` (Jac unpacks only a tuple or a list it knows, and an `any` holding any iterable, as Python unpacks it), `(a, b)`, `return (a, b);`; a starred or nested target takes the items of `list(v)` one at a time, raising Python's `ValueError` when they do not fit; `v` is held in a variable and assigned to each target in turn |
| `if`/`elif`/`else`, `while`, a loop's `else` | The same, with braces |
| `for x in xs:`, `for k, v in d.items():` | `for x in xs { }`, `for (k, v) in d.items() { }` |
| `return`, `break`, `continue`, `assert c`, `assert c, m` | The same, each with its `;`; `assert c, m` whose message is no str literal or f-string is `if not c { raise AssertionError(m); }`, as Jac's `assert` takes a str |
| `pass` | Nothing: an empty block is `{}` |
| `raise E(...)`, `raise E`, `raise E(...) from c`, `raise` | `raise E(...);`, `raise E();` for a class, `raise E(...) from c;`, `raise;` |
| `with a() as x, b():`, a tuple of targets after `as` | `with a() as x, b() { }`, each name bound by `as` declared before it |
| `try:` with `except E as e:`, `except (A, B):`, `except:`, `else:` and `finally:` | `try { } except E as e { } except (A, B) { } except BaseException { } else { } finally { }`. When `e` also has another binding, the handler assigns the exception to that variable and clears it in a `finally` block on every exit. |
| `global x`, `nonlocal x` | Nothing: assigning a global's name, or an enclosing function's local, assigns it |
| `lambda x, y=1: x + y` | `(lambda (x, y := 1) -> any { x + y }) as Callable` |
| `f(*xs, **kw)`, `[*xs, y]`, `{**d, k: v}` | The same |
| `(x := v)` | `(x := v)` |
| `yield v`, `x = yield v`, `yield from xs` | `yield v;`, `x = (yield v);`, `yield from xs;`, in a function that returns `Generator[any, any, any]`: a `yield` gives what `send` sent |
| `async def`, `await`, `async with`, `async for` | The same |
| `del x, xs[i], d[k]`; `del o.a` | `del x, xs[i], d[k];`; `delattr(o, "a");`, and a method's `del self.a` makes its class one Python makes. In a class body, `del x, y;` removes the names from the class namespace at that point. |
| An int, a float, a str, bytes, `True`, `False`, `None`, `...` | The same literal |
| A name that is a Jac keyword, such as `by`; a Python builtin function used as a value (`key=min`); a builtin type used as a value (`defaultdict(tuple)`); a dunder of a builtin class or function (`BaseException.__init__(self, *args)`); in a cpython space, a name only Python's builtins have (`compile`, `exec`, `__builtins__`) | The name behind a backtick, `` `by ``; the builtin through `_builtins` (`key=_builtins.min`); `int`, `float`, `str`, `bytes` and `bool` as they are, `list`, `set` and `dict` as `list[any]`, `set[any]` and `dict[any, any]`, and the others through `_builtins` (`defaultdict(_builtins.tuple)`); the dunder of Python's own class or function, through `_builtins`, `__init__` written `init` (`_builtins.BaseException.init(self, *args)`); the same name, which a cpython space reads as Python's |
| `+ - * / // % ** @ << >> & \| ^`, `- + ~ not`, `and`, `or` | The same operators |
| `== != < <= > >= in`, `not in`, `is`, `is not`, chained | The same comparisons, where only their truth is used (an `if`, a `while`, `assert`, `not`, a test's `and` and `or`); one whose value is kept (assigned, returned, an argument) is Python's operator, `_operator.eq(a, b)`, and a kept chain one after another, `_operator.lt(a, b) and _operator.lt(b, c)`, a middle operand that is computed held where it is computed, `_operator.lt(a, (b_ := f())) and _operator.lt(b_, c)`; in a file of the runtime a cpython space runs on, where a comparison's value is what Python's gives, the same comparison wherever it stands, `a == b`, `a < b < c` |
| `f(a, k=v)`, `o.m(a)`, `C(a)`, `ord(b'B')`, `zip(*rows)` | Calls keep their arguments. An unshadowed Python builtin is called through `_builtins`, including `_builtins.ord(b'B')` and `_builtins.zip(*rows)`, so CPython decides what arguments it accepts. |
| `o.a`, `xs[i]`, `xs[a:b:c]`; `f.a` of a function `f` declared by `def` with no decorator, read, assigned or augmented; a read of an attribute of a module `import` binds that no platform's stubs declare (`threading._register_atexit`) | A function attribute uses `(f as any).a`. An assignment evaluates the value before the receiver. An augmented assignment keeps the receiver it read before evaluating the value. A missing module attribute uses Python's own `getattr` through `_builtins` (`_builtins.getattr(threading, "_register_atexit")`), which `check` checks against its stub |
| `[a, b]`, `{k: v}`, `{a, b}` | The same displays |
| `a if c else b` | `(a as any) if c else (b as any)`. Evaluate only the selected expression and keep its Python type and value. An integer stays exact even if the other branch gives a float. |
| `f"{x!r:>4} and {y}"` | The same f-string |
| `[e for x in xs if c]`, and the set, dict and generator forms | The same comprehension, a tuple of targets in parentheses |

## What is refused

Anything not in the table is refused with E4001, and nothing is written for the file. So is a
construct in the table whose Jac would mean something else (E4005, or E4001 where marked):

- **A comprehension whose variable a function made in it takes.** Python's comprehension has
  one variable, and Jac's a variable for each pass.
- **`global x` in a function inside one whose local `x` is.** Assigning `x` in Jac assigns the
  enclosing function's local.
- **A member declared in two arms of a class body's `if` whose test only the running program
  knows** (E4001). A Jac class declares each member once.
- **A module-level function, class or import that the module's code binds again.** Its Jac
  name is bound once, as the program starts.
- **A top-level `from m import *` whose names port cannot know** from a module outside the project, or from
  one whose `__all__` is not one list of names written out, that imports `*` itself, reaches
  its names through `globals()`, binds one only in a function or deletes one in a block; and
  one that binds a name the importing module also binds.
- **A read of a name nothing in the module binds, nor Python's builtins** (`left_out()`): Python
  raises NameError where it runs.
- **`x is 1`, an int literal past 64 bits.**
- **A string holding a surrogate pair** (`"\ud83d\udc4d"`) in a module of a JS host, whose strings
  are UTF-16 text, in which the pair is the character it stands for. Elsewhere, and a lone surrogate
  everywhere, it is written with its surrogates as escapes, which a Jac string holds apart, as Python's does.
- **A module the source imports that neojac cannot find** (E4016): port checks the Jac it
  writes against it, so the module is installed first, or ported in the same run.
