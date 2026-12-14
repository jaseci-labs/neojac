---
description: What neojac port makes of each JavaScript and TypeScript construct - the Jac it becomes, and what it refuses.
keywords: port javascript, porting JavaScript and TypeScript, JavaScript and TypeScript to Jac
---
# Porting JavaScript and TypeScript

`neojac port` translates a JavaScript or TypeScript source file into a Jac module that behaves
as the file does on a `node` space, or refuses it ([port](../toolchain/port.md)). This page is
the mapping: each construct port translates and the Jac it becomes. It is printed from the table
the translation itself reads (`neojac port --mapping javascript`).

The pinned TypeScript reads the file, a JavaScript file too, and gives every expression its
type. TypeScript's types are erased, so a port checks no type at run time that the source did
not test: a place keeps its type only where every value that reaches it has that type with no
conversion from `any`, and is `any` where a value TypeScript took on trust (an `any`, a cast
that is no upcast, `v!`) reaches it. A sum of strings stays a concatenation. Numeric
arithmetic uses JavaScript's own operators through `js` even when both operands are
numbers. A whole number can still be a JavaScript Number beyond the safe integer range.

In a file of the JavaScript host's runtime, whose values are JavaScript's own, each operation
of `js` that is one of JavaScript's (`js_add`, `js_item`, `js_method`, `js_truthy`, ...) is
the compiler's intrinsic of its name behind `__`, taken from `neojac` as the native runtime
takes its own (`import from neojac { def __js_add(a: any, b: any) -> any; }`, `__js_add(a, b)`),
and a JS host writes it as the operation itself, `(a) + (b)`, with nothing crossing. There
`new C().$init(a)` of a class under a Jac root that the file names is `C(a)`, made as a
program's call makes it; of a class an expression gives, `new (K || D)().$init(a)`, it is what
it is, `__js_method(__js_new(K_or_D), "$init", a)`; and `new X(a)` of any other class but one
of the file's own is `__js_new(X, a)`. JavaScript's forms are intrinsics too: `null` is
`__js_null()`, `[a, ...xs]` is `__js_array(a, *xs)`, `{ a: x, [k]: v, ...o }` is
`__js_object(("a", x), (k, v), *o)`, `k in o` is `__js_in(k, o)`,
`x instanceof C` is `__js_instanceof(x, C)`, a call of a
function value `f(a, ...xs)` is `__js_call(f, a, *xs)`, and `for (const k in o)` and
`for (const x of xs)` are `for k in __js_for_in(o)` and `for x in __js_iter(xs)`, written as those
loops. Nothing of `js` is named there: what it gives that is a function of its own
(`js_promise`, `js_with_length`, ...) is the runtime's module `lib/js`'s, imported from
it as any runtime module imports another. A function there is JavaScript's own: a parameter
whose default is None is the bare parameter, any other default is JavaScript's and applies as
JavaScript applies it, where the argument is undefined, which is None; `*rest` is `...rest`; the
arguments are not counted or bound by name, so a parameter that is an object pattern is one
parameter, the object its callers pass, whose names the body reads from it; a function value
is the function itself, and a
lambda an arrow function. As in other JavaScript spaces, `except any as e` binds the original
value from `catch (e)`. A `throw x` becomes `raise x as any;`, which throws the value directly
without setting its cause.

JavaScript's `this` there is `__js_this()` in every function port writes as no Jac method: a
function, a method or an accessor of an object literal, and a class's member that is given
after the class (a static accessor, a member of a computed key), which is given as itself
named as JavaScript names it, `("get", __js_named(__js_method_value(getter_1), k, "get"))` in its descriptor,
and a method of a computed key `("value", __js_named(__js_method_value(method_1), k, ""))`. A function whose arrow
functions read `this` reads it
once,
first, `this_1: any = __js_this();`, as an arrow function's `this` is the one of the function it
is in. An object literal's method there is an entry of `__js_object`, as JavaScript makes it, an
enumerable property, `("m", m)`; its accessor, named as its class's is, is given after the
object is made, as each
entry after it is, in order, by `Object.defineProperty` with an object literal's descriptor,
enumerable and configurable.

A class there has exactly what its source declares. One that derives a Jac root, `Obj` or
`BaseException`, is a Jac object: its `__init__` is its constructor, the roots' own too, its
fields' defaults are given where JavaScript's `new` makes it, and it is made by
`new C().$init(...)`; no `$name`, `$key`, `$fields` or `$ctor` is made for it, no constructor
it does not declare, no `__repr__` and no setter.

A value there is JavaScript's whatever TypeScript says of it: a property read is
`__js_item(o, "p")` but of `self` and of `globalThis`, a call of a method `__js_method(o, "m", a)`
but of `self`, `super` and a module, a call of a value that is no function or class of the file
`__js_call(f, a)`, `typeof x === "string"` is `__js_typeof(x) == "string"`, `x.length`
`__js_item(x, "length")`, an element `__js_item(xs, i)`, a template `` `a${v}b` `` the
template itself, `__js_template("a", v, "b")`, its text and its values in turn (a tagged
template is refused there), each operator its intrinsic, a `switch` a chain of
`__js_same` tests. Runtime files bind simple names with JavaScript's own destructuring.
`const [a, ...rest] = xs` becomes `(a, *rest) = __js_unpack(xs);`.
In `(a, None, c) = __js_unpack(xs);`, `None` advances the iterator without reading the value.
Property key conversion, function naming, prototype initialization and object destructuring
also use host operations so the core can start without loading a library that depends on it.
Patterns with defaults or nested bindings use `JsUnpack` to step through the
iterator in order. A coroutine there
is JavaScript's async function, `await x` JavaScript's `await`, and a generator JavaScript's own,
`yield from` its `yield*`; a call of a function of the runtime gives a `*` of its arguments
to its `*rest` as JavaScript's spread.

| JavaScript and TypeScript | Jac |
|---|---|
| `const x = 1;` at the top, of a literal, before any other code | `glob x: float = 1.0;` |
| `const t = make();` at the top, which a function reads: before any other code, or after it | `glob t: any = make();`, made where the module starts, in order; `glob t: any;` and `t = make();` in `with entry`, where the statement stands (`= None` of a `var`): a read before the code that makes it raises NameError, where JavaScript throws |
| A top-level function, class, variable or type the file does not export, in an ES module, a CommonJS module (not on `exports`) or a script | `def:priv f`, `obj:priv C`, `glob:priv x`, `type:priv T`: the module's names are the source's exports, as TypeScript has them, and the names the port makes (`given_1`, `length_2`) are private too |
| Any other statement at the top | A statement of the module's one `with entry { }` |
| `function f(a: number, c?: string): number { }`; `function g(a, b = a + 1, c) { }`, a parameter with a default and those after it | `def f(a: float, c: str \| None = None) -> float { }`; `def g(a: any = None, *given_1: any) { got_2: any = js_item(given_1, 0); b: any = js_add(a, 1.0) if got_2 is None else got_2; c: any = js_item(given_1, 1); }`: a default is made at each call, where the argument is left out or undefined, and reads the parameters before it, as JavaScript's; the function's JavaScript `length` counts the parameters before the first with a default or `...`, as Jac's counts those before its `*args`. A function port writes as a `def` named otherwise than its source names it (`made_1`, `m_1`, `fact_1` where its scope has the name) keeps the source's name as its JavaScript `name`: `js_named(made_1, "f")` of `js` where the value is given, `js_named(fact_1, "fact");` after a `const` function that calls itself, and an accessor's `js_named(getter_1, k, "get")`, "get k" |
| `(a: number) => a + 1`, `function (a) { }`, `async (a) => { }` | `lambda (a: float) -> float { return js_add(a, 1.0); }`; a function in a function is a closure in both; one made in a loop that uses the pass's `const` variables takes them as its own, `(lambda (k: str) -> any { return lambda -> str { return k; }; })(k)`, as each pass has its own. Closures over a mutable loop binding share a one-element list for that pass, including a named function declared in the loop. A counted loop gives the next pass its own list before running the step. A `var` stays shared across passes. |
| `const f = (a) => { };`, `const f = function (a) { };` at the top; a function a body declares after a call of it; a closure a `const` in a body holds that reads a variable declared after it | `def f(a: any) { }`; the `def` before the call, after the variables it reads, as JavaScript hoists it; the closure after that variable |
| A function declared in a block, `let f = 3; { function f() { } }`, or in a function inside one that has a variable of its name | `f: float = 3.0; def f_1 { } js_named(f_1, "f");`: a function a block declares is a variable of that block, as its `let` is, and a Jac function has one variable of a name, so where a block or a function around it has a variable of its name it is a `def` of another name, which keeps the source's as its JavaScript `name` |
| A parameter of untyped JavaScript, `function f(a) { }`; a function a call in any file of the run gives more arguments than it names, `f(1, 2)`, and a method of untyped JavaScript | `def f(a: any = None) { }`: JavaScript passes `undefined` for an argument a call leaves out; `def f(a: any = None, *extra_: any) { }`, which takes the arguments past those it names and drops them, as JavaScript does (JavaScript's own call reaches the function through its face, which drops them too); `a: any`, so it checks no more than JavaScript does |
| TypeScript's types: `function f(n: number): string { }`, `let x: string = g();`, `class C { p: number; }`, `(a: T) => a.ok`; a value TypeScript takes on trust: an `any`, a cast that is no upcast (`v as string` of an `unknown`, `v as unknown as T`), `v!` of what may be null | Each place (a parameter, a variable, a field, a return, a lambda's result) keeps TypeScript's type only where every value that reaches it has that type with no conversion from `any`: TypeScript's types are erased, so the port checks no more at run time than JavaScript does. A value taken on trust is `any` (`(v as any)`), and so is every place it reaches, in every file of the run; what a `typeof` or `instanceof` test narrows keeps its type |
| A final object pattern of plain names without defaults, after required parameters, `async function visit({ page, ...more }) {}` | keyword-only parameters, `async def visit(*, page: any, **more: any)`. A literal giving every required key can pass them by name. JavaScript callers pass one object to the function's face. |
| Object parameters with defaults, `({ a = 1, b = 2 }) => a + b`, `({ x = 2 } = { x: 7 }) => x` | one object argument. Read its properties in order and evaluate each default only for `undefined`. Omitting a required object still raises a TypeError. A default for the whole argument runs before its properties are read. |
| `arguments` in `function f() { }`, in `function f(a = 1, b, ...more) { }`, in `function f(a, b) { }` and an object literal's method `m(a, b) { }`, whose `length` counts `a` and `b` | `def f(*arguments_1: any) { }`; `def f(*arguments_3: any) { given_1: list[any] = list(arguments_3); got_2: any = js_item(given_1, 0); a: any = 1.0 if got_2 is None else got_2; b: any = js_item(given_1, 1); more: list[any] = list(given_1)[2:]; }`; `def f(*arguments_1: any) { a: any = js_item(arguments_1, 0); b: any = js_item(arguments_1, 1); }` and `glob length_2: any = js_with_length(f, 2);` (`js_with_length(m, 2)`, a function value's, where it is made), of `js`, which gives it JavaScript's `length`: what the call gave, whatever the function names or defaults |
| `function f(this: T, a) { this.x }` outside a class, or one whose body reads `this`; `f.call(o, a)`; `f.bind(o)`; `this.p` of such a function where `this` is not typed | `def f(self: T, a: any) { self.x }`, its `self` the object JavaScript calls it on (`any` where nothing types `this`); `f(o, a)`; `js_method(js_as_method(f, "f"), "bind", o)`, JavaScript's own `bind` of the method; `js_item(self, "p")`, undefined where the object has no `p` |
| `class C { x: number; constructor(x) { this.x = x; } m() { } }`; `class D extends C { y = 1; constructor() { super(2); } }` of the file's `C`; `class E extends Error { constructor(m) { check(m); super(m); this.c = 1; } }` of a JavaScript class; `static n = 0;`, `static f() { }`; `get p() { }`, `set p(v) { }`; no constructor; `init() { }`, `__init__() { }`; `static get k() { }`, `get [Symbol.toStringTag]() { }`, `*[Symbol.iterator]() { }`, `static [Symbol.hasInstance](x) { }`; `this.q = v` in a method, and nowhere in the constructor; `this.n = v` in a static method, and `C.label = v` from outside the class; in a file of the JavaScript host's runtime, `class X extends Obj { __init__(a) { this.a = a; } }` | In a JavaScript space, `class C { has x: float; def init(x: float) { self.x = x; } def m { } }`; `class D(C) { has y: float; def init { super.init(2.0); self.y = 1.0; } }`, `super.m()`. A constructor that returns a value declares `-> any`. JavaScript's `new` uses a returned object in place of the new instance. A native space uses `obj`. `class E(globalThis.Error) { def init(m: any) { check(m); super.init(m); self.c = 1.0; } }`, a class JavaScript makes, whose `init` is its constructor and `super.init(...)` its `super(...)`; `static has n: float = 0.0;`, `static def f { }`, and a static method that reads `this`, `static make() { return new this(); }`, a class method, `class def make { return cls(); }`, whose `cls` is the class it is called on; `super.get(k)` in a class over one JavaScript makes, `class K extends Map`, is JavaScript's own `super.get(k)`; `has p: T { getter { } setter(v: T) { } }`; `def init(*args: any) { }`, which takes what a call gives as JavaScript's does; a method named `init` or `postinit`, `` def `init { } ``, a method of that name, called as `` o.`init() ``, and one named `__init__` or `__post_init__` refused: those are the own names of a Jac object's constructor and post-initializer; each of the last four defined on the class, or on its prototype, right after it. A read or construction before a top-level class is initialized throws JavaScript's `ReferenceError`. Each computed member evaluates its key once with `js_key`, even if two expressions have identical text. A static getter uses `globalThis.Object.defineProperty(C, "k", globalThis.Object.fromEntries([("get", js_named(js_as_method(getter_1, "k"), "k", "get")), ("enumerable", False), ("configurable", True)]))`, a method writable too, its `self` the `this` JavaScript gives it, so a subclass reads a static accessor as itself; `js_set_item(self, "q", v)` and `js_item(self, "q")`, JavaScript's own property, absent until written, and no field; `js_set_item(cls, "n", v)`, `js_item(C, "label")`: the class's own property, which a subclass that writes it has one of; `obj X(Obj) { has a: any; def init(a: any) { self.a = a; } }`, `__init__` the constructor of a Jac object, which `Obj`'s `$init` calls, the runtime's classes deriving exactly the bases they name |
| A JavaScript class with `static value = make();`, `static [key()] = this.value;` | A JavaScript space evaluates computed keys once, installs the methods, then defines each static field on the class in source order. Initializers see the class as `this`. Each field is a writable, enumerable, configurable own property. |
| A class declared in a function, `function f() { class C extends B { } return new C(); }`; a class expression, `new (class { get a() { } })()`, `const K = class { }` | A declaration in a JavaScript space makes `class C(B) { }` where its statement runs. An expression uses `do { class Class_1 { } ... Class_1 }` to create the class and install its computed members only when that expression runs. The class keeps its JavaScript name, including the empty name and the inferred name `K`. |
| `let x = v;`, `const x: T = v;`, `let x;` | `x: T = v;`, with the type TypeScript gives `x`; `let x;` is `x: any = None;` |
| `var x = v;` in a function: once, among the function's own statements, and read nowhere before it; any other `var` of a function, in a block, a loop's body or a `for`'s head, declared twice, or read before its statement (by a closure too) | `x: T = v;`, as `let`; `x: any = None;` at the function's start, and `x = v;` where each `var x = v;` stands (`var x;` leaves `x` as it is; `for (var k in o)` is `for item_1 in js_for_in(o) { k = item_1; }`): one variable of the function, which every pass and closure shares, `undefined` before its statement. A `var` that names a parameter is the parameter |
| `import.meta`; a CommonJS module's `__filename`, `__dirname`, `require.main === module`; `new.target`; `F.prototype` of a function used as a constructor | `js_meta()` of `js`, `import.meta` of the module on a JS host; `js_meta().filename`, `js_meta().dirname`, `js_meta().main`; a member read off it is the module's own `import.meta` text (`js_meta().env.MODE` is `import.meta.env.MODE`), which a bundler rewrites where it stands, as it rewrites the source's; `new.target` is `js_new_target()` of `js`, the `new.target` of the call that reached the function: a function's, and a constructor's of a class JavaScript makes; `F.prototype` is `js_prototype(F)` of `js`, the prototype of the function's JavaScript face, which JavaScript's `new` constructs with |
| `require(spec)` in a function, or after the file's code has started, of a package, a Node addon or a path the program computes; `require` as a value; `require("./conf.json")` of a JSON file or an addon, anywhere | `createRequire(js_meta().url)(spec)`, `import from "node:module" { createRequire }`: Node's own `require` of the module |
| `if (c) { } else if (d) { } else { }`, `while (c) { }`, of a boolean | `if c { } elif d { } else { }`, `while c { }` |
| `do { s(); } while (c);` | `first_1: bool = True; while True { if not first_1 and not c { break; } first_1 = False; s(); }`: the test after each pass, before the next, a `continue`'s too |
| `switch (s) { case "a": f(); break; default: g(); }`, of string literals, or of number or boolean literals where TypeScript types `s` so | `switch s { case "a": f(); break; default: g(); }`: Jac's falls through as JavaScript's does. A `switch` with any other `case`, `switch (k) { case K.Num: a(); case f(): b(); break; default: c(); }`, is a named `do` block that takes the subject once, tests the cases in order with JavaScript's `===`, and runs the clauses from the one that matched (the default's where none did), falling through as JavaScript's does: `do:switch_1 { subject_2: any = k; at_3: int = 2; if js_same(subject_2, K.Num) { at_3 = 0; } elif js_same(subject_2, f()) { at_3 = 1; } if at_3 <= 0 { a(); } if at_3 <= 1 { b(); break:switch_1; } if at_3 <= 2 { c(); } }`, its `break` a `break:switch_1` |
| `rows: for (const r of grid) { for (const c of r) { if (c < 0) continue rows; } }`; `found: { if (x) break found; f(); }` | `for:rows r in grid { for c in r { if c < 0.0 { continue:rows; } } }`: a named loop or switch. All labels on one statement name the same target. A labelled block, `if` or other non-loop statement outside a switch becomes a named `do` block, `do:found { if x { break:found; } f(); }` |
| `for (let i = 0; i < n; i++) { }`; any other `for`, `for (; i <= n; ++i, ++k) { }`, `for (const end = i + n; i < end; ++i) { }`, `for (;;) { }` | `for i = 0.0 while i < n with i = js_inc(i) { }`; the variables it declares, then `while True { if not first_1 { <step> } first_1 = False; if not <cond> { break; } ... }`, whose step runs before each pass but the first, a `continue`'s too; a `const` it declares is each closure's own, as each pass has its own |
| `for (const x of xs) { }`, `for (const [k, v] of Object.entries(o)) { }`, `for await (const x of g) { }` | `for x in xs { }`; of any other value `for x in js_iter(v) { }`, JavaScript's iterator values (including a Map's entries); a pattern is taken apart first in the body, as a declaration's is; `for await` is `async for x in g { }`, which takes a Jac async generator and JavaScript's async iterable |
| `for (const k in o) { }` | `for k in js_for_in(o) { }`: the keys JavaScript visits, as it visits them |
| `return v;`, `break;`, `continue;` | The same |
| `3`, `2.5`, `0xff` | `3.0`, `2.5`, `255.0`: a number is a float |
| `10n`, in a JavaScript space | `globalThis.BigInt("10")`: JavaScript's own big integer, and its arithmetic JavaScript's, through `js`'s operators (`js_add`, `js_lt`), as of any value that is no number |
| `"a"`, `'a'`, `` `a${s}b` `` of strings | `"a"`, `"a" + s + "b"` |
| `null`, `x === null`, `x == null` | `JsNull`, `x is JsNull`, `(x is None or x is JsNull)`, of `import from js { JsNull }`, which a JavaScript space writes as JavaScript's `null` itself |
| `if (x)`, `!x`, `a \|\| b`, `a && b` of values that are not booleans; `o[k]`, `o[k] = v` but of an array's literal index | `if js_truthy(x)`, `not js_truthy(x)`, `(a if js_truthy(a) else b)`, `(b if js_truthy(a) else a)`; `js_item(o, k)`, `js_set_item(o, k, v);`, of `js` |
| `catch (e) { use(e); }`; Node's `process`, `Buffer`, `setImmediate`, `setTimeout`; Node's `global`, and a name a file sets on it (`global.expect = f;`) or no file declares, in untyped JavaScript | `except any as e { use(e); }` in a JavaScript space, with the original thrown value. Native code uses `except BaseException as caught { e: any = js_error(caught); use(e); }`. Imported from `node:process`, `node:buffer`, `node:timers`; `globalThis`, `js_global("expect")` of `js`: the global object's property where the code runs |
| `true`, `false`, `undefined`, `this` | `True`, `False`, `None`, `self` |
| `a + b`, `a - b`, `a * b`, `a ** b` of numbers; `s + t` of strings | `js_add(a, b)`, `js_sub(a, b)`, `js_mul(a, b)`, `js_pow(a, b)` for numbers, including values past the safe integer range. A JavaScript host emits each operator directly. String concatenation stays `s + t`. |
| `{ a: 1, "b": 2, 3: 4 }`, of any type, a table's (`Record<string, number>`, an index signature) too; `d[k]`, `d[k] = v;` of a table | `globalThis.Object.fromEntries([("a", 1.0), ("b", 2.0), (globalThis.String(3.0), 4.0)])`, JavaScript's own object, a number as a key the string JavaScript makes of it; `js_item(d, k)`, `js_set_item(d, k, v);`, of `js` |
| An object literal's method: `{ m(x) { return this.n + x; } }`, `*m() { }`, `async m() { }`, `[k]() { }` of a computed key | `def m(self: any, x: any) -> any { return self.n + x; }` before the statement and `("m", js_as_method(m, "m"))` of `js` in the object's entries: the object is `self`, and JavaScript cannot construct the method; a generator `def`, an `async def`. A computed method uses `js_key(k)` once for both definition and naming. The `def` is named by the method's key where the key is a name Jac can write that nothing in its scope has, and is `m_1` otherwise, `method_1` for a computed key; the entry js_as_method makes has the key's name, as JavaScript names a method. In a file of the runtime `__js_method_value(m)` gives an ordinary method its JavaScript receiver, name and length. A fresh name or computed key uses `__js_named` to set the property name, including brackets around a symbol's description. Methods cannot be constructed with `new` |
| `{ a: 1, b, [k]: v, ...o }`, `{ __proto__: m, a: 1 }`, `{ get n() { return this.a; }, set n(v) { this.a = v; } }` | The entries run in source order. `js_key(k)` converts a computed key once before the value. `js_spread(target, o)` copies own enumerable properties as data, including a property named `__proto__`. A prototype initializer uses `js_proto(target, m)`. `Object.defineProperty` installs each getter and setter with its JavaScript name and receiver. A later data property replaces an accessor without calling its setter. |
| `o.p` where `o`'s type declares `p`; where it declares it optional; where `o` is untyped, or is a variable, a parameter, a property or a function's result of a type that names its properties which the file gives a value of `any` or what another such place holds, to a fixed point over the file (by an assignment, a spread of one, an argument at a call of the file's own function, a `return`), and `o.m(a)`; `o.m` of a method read as a value; `o.$`, a name that is no Jac name; `o[k](a)` of an untyped `o`; `o.constructor`, `o.hasOwnProperty(k)`, what `o` has only from JavaScript's `Object`; `o.m(a)` where TypeScript knows `o`'s class and the Jac holds `o` as `any` | `o.p`; `js_item(o, "p")` in JavaScript spaces for optional and unresolved properties, including reads on a possibly undefined receiver. On a native host an optional property uses `getattr(o, "p", None)`. `js_item(o, "p")` and `js_method(o, "m", a)`, JavaScript's read and call, a TypeError of `null`; `js_item(o, "m")`, the class's function and not one bound to `o`; `js_item(o, "$")`; `js_method(o, k, a)`, called on `o`, a symbol's key too; `js_item(o, "constructor")`, `js_method(o, "hasOwnProperty", k)`: JavaScript's own, which no Jac class declares; `js_method(o, "m", a)`, the class's own method and no method Jac gives a value of that kind. In a JavaScript space the call evaluates the receiver and property key once, gets the method before its arguments run, then passes each argument and spread element with the original receiver. |
| `callback(first(), extra())` where a parameter or variable holds a function | `js_invoke(callback, first(), extra())` in a JavaScript space. Evaluate even the arguments the function ignores, and let JavaScript supply missing arguments. |
| `const { [key()]: value, 1: first, ...more } = o;` | convert each key once with `js_key` in binding order. Use that same string or symbol for the property read and for exclusion from `js_rest`. |
| `const { a, b: c = 1, ...rest } = o;`, `function f({ a }) { }` | `held = js_destructure(o);` retains the original object before any defaults run. Even `{}` rejects null and undefined. `a = js_item(held, "a");`, `c = 1.0 if got is None else got;`, `rest = js_rest(held, ["a", "b"]);`. A parameter's pattern is taken apart first in the body. |
| `const [a = f(), , ...rest] = v;`, including a typed array or tuple | `with JsUnpack(v) as items { ... }` opens one iterator. `items.take()` reads an item before its default runs. `items.take(False)` skips an item without reading its value. `items.rest()` drains the iterator. Leaving the block closes an unfinished iterator. |
| `f(...xs)`, `[...xs, 1]`, `function f(...xs: number[]) { }`; `[...v]` of a value that is not an array | `f(*xs)`, `[*xs, 1.0]`, `def f(*xs: float) { }`; `[*JsUnpack(v).rest()]`, reading one iterator even when it only defines `next` |
| A global of JavaScript's own libraries: `JSON`, `Object`, `String`, `Number` | `globalThis.JSON`, `globalThis.Object`, ... |
| The types `number`, `string`, `boolean`, `T[]`, a class, `T \| undefined` | `float`, `str`, `bool`, `list[T]`, the class, `T \| None`; anything else is `any`, a table (`Record<string, T>`) too, which is JavaScript's object |
| `a / b` | `js_div(a, b)`, emitted as JavaScript's `a / b`. Each operand is evaluated once, left to right. Division of numbers by zero keeps JavaScript's infinities and NaN. |
| `a < b`, `<=`, `>`, `>=` of numbers; `===`, `!==` of two numbers, strings or booleans | `a < b`, `<=`, `>`, `>=`; `==`, `!=` |
| `a + b`, `a - b`, `a < b`, `<=`, `>`, `>=`, `x += v`, `x -= v`, `+a`, `-a`, `~a` of operands TypeScript does not type as the operator's own, or, in JavaScript, are not sure to be of it (`function f(a = 0) { return a + 1; }`, which a caller may give a string: a kind there is TypeScript's only where every value a variable is given has it, every call of a function that does not escape the file gives its parameter one, or a test such as `typeof a === "number"` narrows it); `a === "s"` of an untyped `a`; `a == b`, `a != b` but of `null` or `undefined`; `a % b`, `a << b`, `>>`, `>>>`, `&`, `\|`, `^` of any operands; a compound assignment or `++`/`--` of a property or an index | `js_add(a, b)`, `js_sub(a, b)`, `js_mul(a, b)`, `js_div(a, b)`, `js_pow(a, b)`, `x = js_inc(x);` for `x++;`, `x = js_dec(x);`, `js_lt(a, b)`, `js_le`, `js_gt`, `js_ge`, `x = js_add(x, v);`, `x = js_sub(x, v);`, `js_number(a)`, `js_neg(a)`, `js_bnot(a)`; `js_same(a, "s")`; `js_loose_eq(a, b)`, `not js_loose_eq(a, b)`, JavaScript's own abstract equality. A local binding named `undefined` keeps its value in both operand positions. `js_mod(a, b)`, `js_shl`, `js_shr`, `js_ushr`, `js_band`, `js_bor`, `js_bxor`. A compound assignment such as `o[k] %= v` saves the receiver and the key before reading the property. It applies `js_mod` to the old value and the right operand, then writes the result with `js_set_item`. A JavaScript space emits these operators directly. |
| `===`, `!==` of two objects or arrays; `x === undefined` | `is`, `is not`; `x is None` |
| `!c`, `c && d`, `c \\|\\| d` of booleans; `c ? a : b`; `-a` | `not c`, `c and d`, `c or d`; `a if c else b`; `-a` |
| `x = v;`, `x += v;`, `x -= v;`, `x *= v;`, `x++;`, `x--;` as statements | `x = v;`, `x += v;`, `x -= v;`, `x *= v;`, `x += 1.0;`, `x -= 1.0;` |
| `f(a)`, `o.m(a)`, `new C(a)` of a class of the run or of a Jac module, `o.x` | `f(a)`, `o.m(a)`, `C(a)`, `o.x` |
| `console.log(a, b)`, `Math.sqrt(x)`, `Math.PI` | The same, on JavaScript's own `console` (`import from "node:console" { default as console }`) and `Math` |
| `[a, b]`, `xs[0]`, `xs.length`, `xs.push(v);` of an array the file's own code alone reaches: iterated, spread or indexed where it stands, or held by a variable that is only read so, its `length`, or a method of an array that keeps it to itself; any other array, `Object.freeze([1])`, `box.add(xs)`, `return [a]`; `[1, , 3]`, a hole, or `[, ...xs, , value]` on a JavaScript host or through the Node bridge | `[a, b]`, `(xs[0] if len(xs) > 0 else None)` (writes use `js_set_item`), `float(len(xs))`, `xs.append(v);`; `js_array([1.0])`, JavaScript's own array, an `any` read through `js`, which crosses to JavaScript as itself where a Jac list crosses as a copy. A sparse array starts as `js_array([])`. A hole advances `length` without defining a property. `js_array_append(a, value)` defines the next own property. `js_array_extend(a, xs)` consumes its iterator before the next element. An absent slot in a spread source contributes its read value, usually `undefined`. |
| Any other method of an array or a string, `xs.join(", ")`, `s.split("")`; a string's `length` | `js_method(xs, "join", ", ")`, `js_method(s, "split", "")`, `js_item(s, "length")`, of `js`: JavaScript's own method, called on the value |
| `x ??= v`, `o.p \|\|= v`, `o[k] &&= v`, as statements or expressions | Evaluate the receiver and key once, read the value, and evaluate and store `v` only when the operator calls for it. An expression uses a `do` block to give the old or new value. |
| `a ?? b`; `o?.x`, `o?.m(a)`, `xs?.[0]` of a value TypeScript types; `f?.(a)` of a name; `o?.m(a)` of a value it does not | `(b if (held_1 := a) is None or held_1 is JsNull else held_1)`, `a` taken once, as JavaScript's `??` stands in for null and undefined and Jac's `??` for None; `o?.x`, `o?.m(a)`, `xs?[0]`; `f(a) if f is not None else None`; `(None if (held_1 := o) is None or held_1 is JsNull else js_method(held_1, "m", a))`, the value taken once and the arguments only where the method is called |
| `export default function f() { }`, `export default class C { }`, `export default f;` of a function, class or variable of the file; `export default make({ a: 1 });`, a value its code makes, before the file's other code | `default def:priv f { }`, `default obj:priv C { }`: the module's default, whose own name the module does not export; `default glob:priv given_1: any = make(globalThis.Object.fromEntries([("a", 1.0)]));`, made where the module starts, in order; `def f { }` and `default glob:priv given_1: any = f;` of a function or class exported by its own name too |
| `<div className="a" {...rest}>text {v}<C x={1} /></div>`, `<></>`; a type `JSX.Element` | The same JSX; `JsxElement`; a function returning one, of one parameter `props`, takes `**props`: its props, as the JSX runtime gives them; one TypeScript types `JSX.Element \| null` returns `JsxElement \| None`, its `return null` a `return None`, which renders nothing |
| `` tag`a${x}b` `` of a function the file declares | `tag(["a", "b"], x)`: the parts, then the values |
| `v as T`, `<T>v`, `v!`, `v satisfies T` | `v` where TypeScript checks it (an upcast, `satisfies`, `as const`, `v!` of what cannot be null); `(v as any)` where it takes it on trust, since nothing checks it at run time |
| `first<string>`, `Parser.parse<T>` | `first`, `Parser.parse`. TypeScript specialization retains the same function or constructor at run time. Reading a method this way leaves it unbound. |
| `await p`; `async function f() { }`; `async () => { }`; `await p` in a module's code; `await v` of a value TypeScript types as no promise, or as `any`, on a JS host | `await p`; `async def f { }`; an `async def` of its own, declared before the statement that makes it; `await p` in `with entry`, which makes the module's code a coroutine run to its end; `await globalThis.Promise.resolve(v)`, as JavaScript awaits it |
| `function* f() { yield v; yield* xs; }`, `const x = yield v;`, a generator's method or function expression; `async function* f() { yield v; }`, and `g.next(v)`, `g.return(v)`, `g.throw(e)` of an async generator | `def f -> Iterator[any] { yield v; yield from xs; }`, `x: any = yield v;`, which is what the generator's `next` was given; a generator that never yields starts with `yield from [];`. An async one declares the generator type. A function expression is a `def` of its own, declared before the statement that makes it, named by its own name where nothing in its scope has the name and `made_1` (`job_1` of an async one) otherwise, given as `js_named(made_1, "f")`, whose JavaScript `name` is the source's; an async generator is `async def f -> AsyncGenerator[any, any, any] { yield v; }` in a JavaScript space. `return yield* it;` is `return (yield from it);`, with sent values, errors, closing and the final result delegated to the iterator. Its `next` `js_method(js_async_generator(g), "next", v)` |
| `throw new TypeError(m);` | `raise new(globalThis.TypeError, m) as any;` in a JavaScript space, `raise js_thrown(js_new(js_global("TypeError"), m));` in native code |
| `try { } catch { } finally { }`, and `catch (e)` where the block does not use `e` | `try { } except any { } finally { }` in a JavaScript space, `except BaseException` in native code |
| `/a+/g` | `new(globalThis.RegExp, "a+", "g")` |
| `new C(a)` of a class JavaScript keeps: a package's, or a file's that stays JavaScript | `new(C, a)` in a JavaScript space, `js_new(C, a)` in native code |
| `typeof x === "string"`, `"boolean"`, `"number"`, `"undefined"`, `"function"`, `"object"` | `isinstance(x, str)`, `isinstance(x, bool)`, `(isinstance(x, float) or globalThis.Number.isInteger(x))`, `x is None`, `callable(x)`; of any other name `js_typeof(x) == "object"`, JavaScript's `typeof` |
| `typeof x`, `typeof x === expected`, `typeof x === typeof y` | `js_typeof(x)` yields a string. A comparison with another expression evaluates both operands in source order and keeps JavaScript's strict or loose equality. |
| `delete o.p`, `delete o[k]`, in a module or a strict script, of an object of no class port writes as an `obj` | `js_delete(o, "p")`, JavaScript's `delete`, of a table's key too |
| `void e` | `do { e; None }`; `e;` as a statement |
| `[a, b] = [b, a];`, `[x, , y] = f();`, `[o.p = 1, ...tail] = xs;` | Iterate the right side once with `JsUnpack`. Evaluate each target before taking its item and assign it before advancing again. As an expression, give the original source. |
| `a, b` (the comma operator), `x++`, `++x`, `o.p++`, `++o[k]` and `(o.n -= 1)` used as values | `do { a; b }` or two statements. A postfix step gives the old numeric value, as in `do { old_1 = js_numeric(x); x = js_inc(old_1); old_1 }`. A prefix step and an assignment give the new value. A property update holds the receiver and key before reading the property, even when a getter changes either variable. |
| `x instanceof C`, `k in o`, `a === b` of values TypeScript does not type, `` `n=${n}` `` of a number | `isinstance(x, C)`, `js_in(k, o)`, `a is b`, `"n=" + globalThis.String(n)` |
| `import { a, b as c } from "pkg";`, `import d from "pkg";`, `import * as ns from "pkg";`, `import "pkg";`, `import { f } from "./helper.js";`, `import "./setup.js";`; `export function f`, `export const x`, `export class C`; `export { f as g };` of a function or class; `export { a, b as c } from "pkg";` of a package | `import from "pkg" { a, b as c }`, `{ default as d }`, `{ * as ns }`, `import "pkg";`, `import from "./helper.js" { f }` of a file that stays JavaScript, `import from .helper { f }` of a Jac module of the program (one the run ports, or a module a path alias of `tsconfig.json` names, `@/lib/utils`), `import from .setup {}` of one imported for what its code does (`import "./setup.js";`), which takes no name of it and which a JavaScript host starts where it is imported; the declaration, a Jac module's names being its own; `glob g: any = f;`; `include from "pkg" { a, b as c }`, which gives the package's names as the module's own. A project re-exports names from a JavaScript module in its space with an `include` wire. `export *` gives the named exports and leaves out the default. |
| `const fs = require("fs");` at the top; `exports.f = f;`, `exports.f = function () { };` | `import from "fs" { default as fs }`; nothing, `f` is the module's; `def f { }` |
| `module.exports = f;`, `module.exports = function f() { };`, `module.exports = v;` before the file's code | `default def f { }`; `default glob <file's stem>: any = v;`: the module's default, which a `require` of it gives. A top-level constant already bound to that value becomes the default itself, including a function declared with `const` that bears the file's name. |
| `exports` used as a value in a CommonJS module: `exports["a-b"] = f;`, `Object.values(exports)` | A private default global holds `module.exports`. The variable `exports` starts with the same object. Assigning either one leaves the other binding alone. `exports = module.exports = {}` gives them both the new object. Property writes update the object held at the time of the write. |
| `const x = require("./m");`, `const { a } = require("./m");` of a file ported with it, or of a JavaScript file of the project that stays | `import from .m { default as x }` of a module that gives one value; `import from . { m as x }` of one that gives its names, the module whole; `import from .m { a }`; a module whose file's stem is no identifier by its quoted path, `import from "./tally-error" { default as x }`, and taken whole it is refused |
| `type T = ...;`, `interface I { }`, `import type`, `declare ...`, an overload's signature, a namespace that TypeScript erases; `export type T = ...;`, `export interface I { }`, `export type { T }`, `export type { T } from "./m"` of a module of the program | Nothing: TypeScript erases them, and a value of such a type is typed as TypeScript resolves it; `type T = any;`, a name of the module a TypeScript file may import while it stays and after (`include from .m { T }` of a re-export), and `type T = C;` of the file's class `C` |

## What is refused

Anything not in the table is refused with E4001, and nothing is written for the file. So is a
construct in the table whose Jac would mean something else (E4005):

- **Delegating or returning a value from an async generator outside a JavaScript space**
  (E4048). A native `AsyncIterator` only yields items.
- **`super` in an object literal's method or accessor.**
- **A variable declared inside the block of another of its name, where a third of its name
  is renamed already.** A Jac function has one variable of a name, so the inner one is a
  variable of another name, as is one a function inside another declares where the other
  has a variable of its name; one at a time.
- **A top-level variable that functions use, made in a `for` statement's head.**
- **A function called before a variable it reads is declared.** Jac declares it after them.
- **In a file of the JavaScript host's runtime, a class with both a `constructor` and an
  `__init__`, an `__init__` in a class that derives no `Obj`, and a `constructor` in one that
  does.** A Jac object is made blank by JavaScript's `new`, and `Obj`'s `$init` calls its one
  constructor, `__init__`. Two are not refused: one that only calls `super()` and gives fields
  their defaults, which are the fields' defaults; and the graph runtime's `Node` and `Edge`'s
  `constructor() { super(); jid_give(this); }`, for which port writes nothing, since a node's
  and an edge's id is given where one is made by what the root of its kind has.
- **A step after `?.` in one chain, and `?.()` of a function that is more than a name.**
- **`delete` in a script that is not strict.** It gives false there where a module throws.
- **`delete` of a property of a class port writes as an `obj`, or of one of its objects.** A
  Jac object has exactly the fields its class declares, each always there.
- **`arguments` in a class method whose JavaScript `length` counts a parameter** (one before
  the first with a default or `...`). A method's `length` is its class's to give.
- **A class's `length`, `name` and the other properties JavaScript's Function gives it.**
- **`export default` of a function or class expression, of a value after the file's code has
  started, and `export =`.** An expression's function is named `default` in JavaScript.
- **A variable exported both as the default and by its own name.** JavaScript's default is
  the value it has where `export default` stands, apart from the variable.
- **A `var` outside a function, a hoisted `var` a pattern declares, and a `var` of the name of
  a function or class the same function declares.** A hoisted variable is declared at the
  function's start and assigned where its `var` stands, and a pattern declares; JavaScript
  makes one variable of a `var` and a function of one name.
- **A class in a function, and a class expression, outside a JavaScript space.** JavaScript
  makes a class each time the statement runs; a native Jac class is made once.
- **A closure over a `for`'s own `let`.** Each pass has its own, which the step changes after
  the closure is made.
- **`import.meta.glob`.** A bundler expands its patterns from the module's own place, and the
  files they match are the sources, where a ported module's JavaScript is not emitted.

The JavaScript host runtime ports in dependency order. Its core imports the async generator
adapter in `lib/agen.js`. The mobile modules `mobui.js` and `lib/_sys_platform.hermes.js`
need a project with the React Native UI plugin and its `react-native` package installed.
Without that dependency port reports E4016 and leaves the source in place.

Each construct the table lists keeps its meaning: a property of `undefined` or `null` throws
JavaScript's TypeError, an element past an array's end and a key an object lacks are `undefined`,
and `?.` stops at `null` as well as `undefined`.
