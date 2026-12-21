---
description: Functions at paths of their own (@restspec) - the method and path, an unenveloped reply and a page as Markup, arguments from the query, the body and the path, parts of a path that vary, and a function that takes the whole request and gives a whole reply, a redirect, a cookie or events.
keywords: @restspec, envelope, produces
keywords#a-path-with-parts-that-vary: a path that varies
keywords#the-request-and-a-whole-reply: a whole reply, redirect, cookie
---
# Paths of their own: @restspec

`@restspec` serves a function at a path the project chooses, beside its `/__jac/call/` URL.

```jac
@restspec(method=HTTPMethod.GET, path="/robots.txt", envelope=False)
def:pub robots -> str {
    return "User-agent: *";
}

@restspec(method=HTTPMethod.GET, path="/status")
def:pub status -> dict[str, int] {
    return {"up": 1};
}
```

```sh
curl http://127.0.0.1:8000/robots.txt    # User-agent: *
curl http://127.0.0.1:8000/status        # {"ok": true, "data": {"up": 1}}
```

A page is such a function, of a server that has no browser space, that returns
[`Markup`](components.md#jsx-in-a-native-space-markup): its result is the HTML, sent as
`text/html; charset=utf-8` with no envelope, and `headers` keeps it out of another site's frame.

<!-- example: not checked: it is one function of a served app -->
```jac
@restspec(
    method=HTTPMethod.GET,
    path="/about",
    headers={"Content-Security-Policy": "default-src 'none'; frame-ancestors 'none'"}
)
def:pub about -> Markup {
    return <html><head><title>About</title></head><body><p>A page of this app.</p></body></html>;
}
```

`@restspec(method, path, produces=None, envelope=None, headers=None)` is a
[decorator](../language/decorators.md): it records the route on the function as the program
compiles, and nothing is registered as the module starts.

| Argument | Meaning |
|---|---|
| `method` | `HTTPMethod.GET`, `POST`, `PUT`, `PATCH` or `DELETE`, its five members: another is E1030. One path may have a function for each method. A request with a method the path has no function for is answered as one no route takes: a served page's file where a page is served at that path, else 404. |
| `path` | Absolute: one that does not start with `/` does not compile. A segment written `{name}` takes that segment of a request's path, which is the parameter `name`'s value: `/orders/{id}` answers `/orders/42` |
| `envelope` | `True`: the reply is the JSON envelope. `False`: the body is the function's result, which must be a `str` or a `Markup`. Left out, `False` for a function declared to return `Markup` and `True` for any other |
| `produces` | The `Content-Type` of an unenveloped body. Left out, `text/html; charset=utf-8` for a function declared to return `Markup` and `text/plain` for any other |
| `headers` | Headers an unenveloped body is sent with, a dict written at the decorator: what a page says of where it may be shown and what it may load (`Content-Security-Policy`, `X-Frame-Options`, `Cache-Control`). A refusal and a failure are the JSON envelope, sent with none of them |

## The path and its arguments

Its access tag guards the route as it guards its endpoint: `:pub` for anyone, `:prot` for a
signed-in caller (401 otherwise), untagged for requests with the deployment's key (403 otherwise).

A function with parameters is given them by the request: by name, from the query string, then
from the fields of a JSON object sent as the body, which give a name the query gives too. A name
the query gives twice takes its last value. A function of no parameters reads neither: its query
and its body are not looked at.

```jac
@restspec(method=HTTPMethod.GET, path="/add")
def:pub add(a: int, b: int = 10) -> int {
    return a + b;
}

@restspec(method=HTTPMethod.POST, path="/repeat")
def:pub repeat(text: str, times: int = 1) -> str {
    return text * times;
}
```

```sh
curl 'http://127.0.0.1:8000/add?a=2&b=3'                    # {"ok": true, "data": 5}
curl 'http://127.0.0.1:8000/add?a=2'                        # {"ok": true, "data": 12}
curl -X POST -d '{"text": "ab", "times": 3}' http://127.0.0.1:8000/repeat
                                                            # {"ok": true, "data": "ababab"}
curl 'http://127.0.0.1:8000/add?b=3'                        # 400: add: missing field 'a'
```

- **A query's value is a parameter's as it is written** where the parameter is a `str`, and the
  JSON it reads as otherwise (`?a=2` is the int 2, `?tags=["x"]` a list); a value that reads as no
  JSON is given as written, for its parameter's type to refuse.
- **A name in the query that is no parameter's is not read,** so a link's own (`?ref=`,
  `?utm_source=`) reaches a route as it reaches a page. A body's field that is no parameter's, a
  parameter with no default that is given no value, and a value of the wrong type are each 400,
  with the JSON envelope, as an endpoint's are.
- **A segment of the path written `{name}`** gives the parameter `name` that segment of the
  request's path, decoded (`%20` is a space), by the rule a query's value is given by; it is the
  value whatever the query or the body says of the name. Each `{name}` is a parameter of the
  function, or the program does not compile (E0109). A segment matches one that is not empty, so
  `/orders/{id}` answers neither `/orders/` nor `/orders/4/2`, and a path written without one is
  matched first: `/items/special` beside `/items/{n}` answers `/items/special` itself. Two paths
  with segments that could both match one request are refused
  ([below](#a-path-with-parts-that-vary)). A `{` or `}` that is not a whole segment, `{name}` or
  `{name...}`, or a name given twice, does not compile (E0109).
- **What a segment gives is the caller's:** `%2F` decodes to a `/` inside the value and `..` is a
  value like any, so a value used as a file's name is checked first. A parameter that is not a
  `str`, `str | None` among them, is given the JSON the segment reads as (`null` is `None`). A
  route's path is matched before a page's files, so `GET /{slug}` answers `/robots.txt` too.
- **A body that is not a JSON object** is 400, `the request is not JSON` or `the request is not a
  JSON object`, after the access tag is checked.
- **A `File` is given as its fields,** and is looked up and held to the function's `@accepts` as one
  given to an endpoint is ([Files](files.md#what-an-endpoint-accepts)). Its bytes are sent for an
  endpoint. An untagged function that no other space is wired to is none, so its route takes a
  file the app already keeps.

Its arguments are checked as the program compiles: a missing `method` is E1050, an `envelope`
that is not a `bool` is E1053, an unknown keyword is E1052, and a path that does not start with
`/` is E0109. So is a parameter whose type is not
[sendable](crossings.md#what-crosses-and-in-what-form), such as an `any`: the message names the
parameter, and a `:pub` or `:prot` function is E1308 too. It decorates a function: on a walker or
a class it is E1247. Each but E1308 is reported at the `@restspec` that is wrong, with the line of
stdjac that refused it as the report's frame.

## A path with parts that vary

A part of the path written `{name}` takes any one part of a request's path, as
[above](#the-path-and-its-arguments), and one written `{name...}`, the last, takes the rest of it,
slashes and all. Each is the value of the parameter of that name, decoded of what a URL writes
with `%`:

```jac
@restspec(method=HTTPMethod.GET, path="/docs/{version}/{page...}", envelope=False)
def:pub doc(version: str, page: str) -> str {
    return f"{page} of {version}";
}
```

```sh
curl http://127.0.0.1:8000/docs/v2/apps/server.md   # apps/server.md of v2
```

- **A fixed path is answered before one that varies:** `/docs/latest` is the function at that
  path, whatever `/docs/{version}` says.
- **Two paths that vary and could both answer one request are refused** as the program compiles
  (E0109, naming both): `/docs/{version}` and `/{area}/latest` both answer `/docs/latest`. One
  that has a fixed part where the other's varies is told apart only by being fixed, so give each
  a part of its own. Functions for different methods do not meet: `GET /orders/{id}` and
  `DELETE /orders/{id}` are two routes of one path.
- `{name...}` takes the rest only after the slash before it: `/docs/v2/` gives `page` `""`, and
  `/docs/v2` is no match.
- A part is a whole part (`/a-{x}` is E0109), and each has a parameter of its name.

## The request, and a whole reply

A function at a path may take the request and answer a whole reply, stdjac's `Request` and
`Response` (`import from stdjac { Request, Response }`), which a transport carries
([stdjac](stdjac.md#transport)):

<!-- example: not checked: it is one function of a served app -->
```jac
import from stdjac { Request, Response }

@restspec(method=HTTPMethod.POST, path="/hello")
def:pub hello(asked: Request) -> Response {
    return Response(
        status=303,
        ctype="text/plain",
        headers={"Location": "/", "Set-Cookie": "seen=1; HttpOnly; Secure; SameSite=Lax"},
    );
}
```

- **`Request`** is the method, the `path`, the `query` as written after `?`, the `headers` by
  their names in lowercase, the `body` as bytes, and the `client` it came from. A cookie is its
  `cookie` header.
- **`Response`** is the `status`, the `ctype`, the `headers` and the `body`, sent as they are: a
  redirect is a status and a `Location`, a cookie a `Set-Cookie`. `headers=` of `@restspec` is not
  added to it.
- **A reply sent as it is made** is a `Response` whose `events` is an iterator of bytes: the
  reply is `text/event-stream` with the `status` and `headers` given, and each piece is sent as
  the iterator makes it, as it is, so the function writes the events' own lines (`data: ...` and
  a blank line). The pieces are made within the call, as a [stream's](server.md#streams) items are: what
  making them changes in the graph is written when they end, and a client that goes closes the
  iterator where it paused.

<!-- example: not checked: it is one function of a served app -->
```jac
import from stdjac { Request, Response }

def counted(upto: int) -> Iterator[bytes] {
    for n in range(upto) {
        yield f"data: {n}\n\n".encode();
    }
}

@restspec(method=HTTPMethod.POST, path="/count")
def:pub count(asked: Request) -> Response {
    return Response(ctype="text/event-stream", events=counted(int(asked.body.decode())));
}
```
- **Beside the request, such a function takes each part of its path that varies,** as a `str` of
  that part's name, and nothing else (E0109): the query and the body are the request's, for the
  function to read.
- **Such a function is served at its path alone,** not at `/__jac/call/`: what it takes and gives
  crosses no wire. The built app's list of what can be called and its OpenAPI document leave it
  out, as they leave out every path of `@restspec`'s.
- **Its access tag and `@limit` mean what they mean for any endpoint:** `:prot` is 401 with no
  signed-in caller, before the function runs; `root` is the caller's; an untagged one answers only
  the deployment's key; `@limit` counts its calls by the caller, or else by the client.

A path is served by a transport that serves paths, as the standard one, `http`, does. Under one
that carries calls between apps and nothing else, a program with a `@restspec` function (or a
page of the project's) does not start:

```text
api can't start with the transport it was given: it serves `svc.robots` at /robots.txt, and that transport carries calls and serves no paths. Bind one that serves them in jac.toml's [transport], or pick it where the program runs with JAC_TRANSPORT.
```

The pages a library brings, stdjac's sign-in pages among them, are not the project's to ask for,
and do not stop it: under such a transport they are not reached, as the auth's own routes are not.
