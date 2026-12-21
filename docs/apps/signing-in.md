---
description: Signing in - what a :prot endpoint needs, sign_in() and the other functions a page signs in with, a page's own sign-in form, the routes every serving app answers under /__jac/auth/, signing in a program that shows no page, checked addresses and new passwords by mailed links, and the sign-in pages stdjac serves.
keywords: sign-in, signing in, sign in, sign_in, sign_out, signed_in, signed_in_as, signed_in_name, signed_in_account, sign_in_asks, sign_in_with, finish_sign_in, forgot_password, mail_check, check_address, reset_password, device_sign_in, /__jac/auth, device sign-in, mailed link, password reset, jac_token
---
# Signing in

A `:prot` function or walker answers only a signed-in caller, and `root` inside it is that
caller's own ([Crossings](crossings.md)). Who a caller is, and how one signs in, is the project's
`auth` plugin's to say ([Plugins](plugins.md)): a module says only `:prot` and `root`, and a page
only `sign_in()`. The standard plugin, `accounts`, keeps usernames and passwords
([The accounts plugin](accounts.md)). Inside an endpoint, `caller()` names who is calling
([Serving a space](server.md#who-is-calling)).

## In a page

A page names no way of signing in. It asks with the functions of `@jac/runtime`, and the
plugin's form or redirect does the rest. Each is awaited:

| Function | Does |
|---|---|
| `await sign_in()` | Signs the caller in. It gives `True` once they are, at once for one signed in already, and `False` if they turned the form away |
| `await sign_out()` | Ends the caller's session |
| `await signed_in()` | Whether the caller is signed in |
| `await signed_in_as()` | Who the caller is signed in as, or `""` |
| `await signed_in_name()` | What the caller is called: the name the plugin gave as they signed in, where it has one (their login at the service they signed in through), else who they are; `""` for no one |
| `await signed_in_account()` | `{user, name, checked, mails}` for the signed-in caller, `None` for no one: who they are, what they are called (as `signed_in_name()`), whether the app mails a link that checks an account's address (`mails`) and whether theirs is checked (`checked`) |

A token the plugin no longer takes (the session ended or ran out) is forgotten as any of these
asks who the caller is, so the page is signed in to no one.

<!-- example: not checked: a page is a module of a browser space, with JSX and crossings -->
```jac
import from "@jac/runtime" { RemoteRejected, sign_in }

def:pub page -> JsxPage {
    has notes: list[str] = [];
    has error: str = "";

    async def load {
        try {
            notes = (await (root spawn MyNotes())).texts;
        } except RemoteRejected as e {
            error = e.detail;
        }
    }

    async def enter {
        if await sign_in() {
            await (root spawn AddNote(text="first"));
            await load();
        }
    }

    async can with entry {
        await load();
    }

    return <section>
        <button onClick={enter}>sign in</button>
        <p>{error}</p>
        <ul>{[<li key={t}>{t}</li> for t in notes]}</ul>
    </section>;
}
```

Before signing in, `MyNotes` (a `walker:prot`) is refused and the page shows
`This needs a signed-in caller.`; after, it lists the notes.

What `sign_in()` shows is the plugin's:

- **A form,** for a plugin that asks for something: the standard `accounts` plugin's has a
  username, an email and a password, with `Sign in` and `Create account`
  ([Accounts](accounts.md)). It is shown over the page, says what the
  plugin refused a try with, and goes when the caller is signed in or cancels. Where the plugin
  mails a link that sets a password, it has `Forgot your password?` too, which asks for one for
  the account the username names and says that it was mailed
  ([below](#checked-addresses-and-new-passwords)).
- **A place to go,** for a plugin that signs callers in elsewhere, or for one of a form's
  buttons that does (`Continue with GitHub`): the page leaves for it, and the caller comes back
  signed in, to the page they left from.
- **Nothing,** for a caller the plugin knows already.

The form is the runtime's own, built of plain elements whatever the space's `ui` plugin, so one
page works under every auth plugin. Its parts carry classes a project's style sheet styles:
`jac-sign-in` (what covers the page), `jac-sign-in-form`, `jac-sign-in-field`,
`jac-sign-in-input`, `jac-sign-in-error`, `jac-sign-in-told` (what it says in that place when
nothing was refused), `jac-sign-in-actions`, `jac-sign-in-action`, `jac-sign-in-cancel` and
`jac-sign-in-forgot`. Its own rules are written with `:where()`, so any rule of the project's
wins over them, and are a style sheet the document adopts, so the form is styled under a
Content-Security-Policy of `style-src 'self'` too ([jac.toml](../reference/jac-toml.md#a-spaces-headers)).

The session's token is kept in the browser's `localStorage` (under `jac_token`) and sent with
every crossing; the name the plugin gave with it is kept beside it (under `jac_name`).

**On a phone** (a `hermes` space) the same call shows the same form, drawn by the `react_native`
plugin with React Native's own views over the app: a field for each the plugin asks for, a button
for each way of signing in that answers in place, `Forgot your password?` where the plugin mails
such links (the link is opened in a browser), and Cancel. A way of signing in that leaves for
a page (GitHub, Google) is not offered there: a page has no way back into the app. Where the plugin offers
only such ways, `sign_in()` raises `RemoteRejected`.

### A page's own sign-in

A page that draws a sign-in form of its own (one that makes accounts first, say), or that a link
the app mailed opens, does it with these functions of `@jac/runtime`. None hands the page a token:
the session each makes is kept where `sign_in()` keeps it, and each refusal raises `RemoteRejected`
with the plugin's reason (`RemoteUnavailable` where the app cannot be reached).

| Function | Does |
|---|---|
| `await sign_in_asks()` | What signing in asks for: `{fields, actions, redirect, forgot}`. Each field has `name`, `label`, `secret` and `choices`; each action (a way of signing in) `name`, `label`, the fields it `needs`, and, for a way done at another service, its `redirect`; `redirect` is where to sign in for a plugin that asks nothing here; `forgot` names the field that names an account for `forgot_password`, `""` where the plugin mails no links. `None` when the plugin signs the caller in at once, without asking (a desktop app's own window), the session kept |
| `await sign_in_with(action, given)` | Signs the caller in by `action`, one of `sign_in_asks()`'s, with `given`, a dict of each field it needs to what the caller wrote. An action done at another service leaves for it, and nothing after the call runs: the caller comes back signed in, to the page they left |
| `await finish_sign_in()` | On the page another service sends the caller back to (the app's `/__jac/auth/<way>`): signs them in by what the service sent, in the address's query, with what the way kept as they left, and goes back to the page they left, a path of the page's own origin and no other. Nothing after it runs once it succeeds |
| `await forgot_password(name)` | Asks for a link that sets a new password, mailed to the account `name` (a username or an address) names. Whether there is one is not said |
| `await mail_check(address)` | Mails the signed-in caller a link that checks their account's address: to the one it has, or to `address` for an account with none (`""` otherwise) |
| `await check_address(token)` | Checks an address by the token of the link mailed to it |
| `await reset_password(token, password)` | Sets the password by the token of the mailed link: the account's other sessions end, and the caller is signed in to it |
| `await device_sign_in(code, allow)` | Signs in the program showing `code` (`neojac login`) as the signed-in caller where `allow` is `True`, else turns it away |

A mailed link carries its token in its fragment, `/__jac/auth/check#<token>`
([below](#checked-addresses-and-new-passwords)): the page reads it from `location.hash` and passes
it on. stdjac's own pages at `/__jac/auth/`, which every serving app carries, are written in Jac
with these functions and nothing else ([The sign-in pages](#the-sign-in-pages)).

<!-- example: not checked: a page is a module of a browser space, with JSX -->
```jac
import from "@jac/runtime" { RemoteError, sign_in_asks, sign_in_with, signed_in_account }

def:pub page -> JsxPage {
    has who: str = "";
    has said: str = "";
    has asks: any = None;
    has given: dict[str, str] = {};

    async def load {
        me = await signed_in_account();
        if me is not None {
            who = me.name;
        } else {
            asks = await sign_in_asks();
        }
    }

    async def make_account {
        try {
            await sign_in_with([a for a in asks.actions if a.name == "register"][0], given);
            await load();
        } except RemoteError as e {
            said = e.detail;
        }
    }

    async can with entry {
        await load();
    }

    if who != "" {
        return <p>Signed in as {who}.</p>;
    }
    return <section>
        <input onChange={lambda (e: any) { given["username"] = e.target.value; }} />
        <input type="password" onChange={lambda (e: any) { given["password"] = e.target.value; }} />
        <button onClick={make_account}>Make an account</button>
        <p>{said}</p>
    </section>;
}
```

## What the app serves

Whatever the plugin, the app serves these routes. The functions above call them, and a program
that is not a page calls them itself:

| Request | Reply's `data` |
|---|---|
| `GET /__jac/auth/` | What signing in takes: the `fields` to give and the `actions` they are given to, or a place to go (`redirect`), or the `session` of a caller the plugin knows already |
| `POST /__jac/auth/<action>`, a JSON object of what the action needs | `{"user": ..., "token": ..., "name": ...}`: the caller is signed in. `name` is what they are called where that is not who they are, as the name another service knows them by, and `""` otherwise |
| `GET /__jac/auth/me` | `{"user": ..., "checked": ..., "mails": ...}`, or 401 for a caller no one knows: whether the plugin checked their address, and whether it checks addresses at all ([below](#checked-addresses-and-new-passwords)) |
| `POST /__jac/auth/logout` | `null`; the caller's session is ended |
| `GET /__jac/auth/<action>?...` | Not JSON: the page a caller comes back to from the place an action sent them, below ([The sign-in pages](#the-sign-in-pages)) |
| `POST /__jac/auth/device`, `{}` | A program that shows no page begins to be signed in: the `code` it shows, the `secret` it collects with, the `page` to send the person to, and `lasts` and `every`, in seconds ([below](#a-program-that-shows-no-page)) |
| `GET /__jac/auth/device` | Not JSON: the page at which someone signs such a program in ([The sign-in pages](#the-sign-in-pages)) |
| `POST /__jac/auth/device/allow`, `POST /__jac/auth/device/refuse`, `{"code": ...}` from a signed-in caller | `null`; the program showing the code is the caller's, or is turned away |
| `POST /__jac/auth/device/session`, `{"secret": ...}` | The program's session, once; `null` while no one has answered |
| `POST /__jac/auth/check/mail`, `{}` or `{"address": ...}` from a signed-in caller | `null`; a link that checks their address is mailed to it ([below](#checked-addresses-and-new-passwords)) |
| `GET /__jac/auth/check`, `GET /__jac/auth/reset` | Not JSON: the page a mailed link opens ([The sign-in pages](#the-sign-in-pages)) |
| `POST /__jac/auth/check`, `{"token": ...}` | `null`; the address the link was mailed to is checked |
| `POST /__jac/auth/forgot`, `{"name": ...}` | `null`; a link that sets a new password is mailed to the address of the account the name names |
| `POST /__jac/auth/reset`, `{"token": ..., "password": ...}` | `{"user": ..., "token": ..., "name": ...}`: the password is set, and the caller signed in |

A sign-in the plugin refuses is 400 `rejected` with its reason, and 429 with a `Retry-After`
header for one made too often. `me`, `logout`, `device`, `check`, `forgot` and `reset` are the
app's own: a plugin names no action so.

An action done elsewhere has a `redirect`, the place to go, and may have `keeps`: values the page
that leaves keeps in its tab. The other service sends the caller back to
`GET /__jac/auth/<action>` with what it gave them. The page served there posts that, with what
was kept, to `POST /__jac/auth/<action>`, keeps the session, and goes back to the page the caller
left from. So a plugin can tell the caller who left from one who was only handed the way back:
the second kept nothing.

### A program that shows no page

A command in a terminal, or any program of the app's that has no page to show a form on, is
signed in by someone at a page of the app. The app serves all of it: there is no code of the
project's, and the form is the plugin's, as a page's `sign_in()` shows it.

1. **The program begins,** with `POST /__jac/auth/device`. It is answered a code, a secret, and a
   page:

   ```text
   {"ok": true, "data": {"code": "WRQB-NRZQ", "secret": "<64 hex digits>",
                         "page": "/__jac/auth/device?code=WRQB-NRZQ", "lasts": 600, "every": 2}}
   ```

2. **It sends the person to the page,** at the app's address, and shows them the code. The page
   signs them in, by whatever the plugin takes (an account made there, where the app makes
   accounts), shows the code, and asks whether the program is theirs: `Sign it in` or
   `Turn it away`.
3. **It asks for its session** every `every` seconds, with
   `POST /__jac/auth/device/session` and its secret: `null` until the person has answered, then
   `{"user": ..., "token": ..., "name": ...}`, once. One turned away is 400 `rejected`
   (`this sign-in was turned away`), and so is one that waited longer than `lasts` seconds
   (`this sign-in waited too long, or was never begun: begin again`).

The session is the program's own: ending the page's session leaves it, and ending it leaves the
page's. The secret never leaves the program, and the code alone signs no one in: it names the
program to a caller who is signed in already. So the page says what the answer means, and a
person sent to it by someone else turns the program away.

The page is sent with headers that keep it out of another site's frame and load nothing but the
app's own script and style ([The sign-in pages](#the-sign-in-pages)).

A plugin that signs no such program in refuses each step (`rejected`, with its reason).

### Checked addresses and new passwords

A plugin that keeps its accounts' addresses checks each by a link mailed to it, and sets a
forgotten password again by another, where the app sends mail ([The mail an app
sends](accounts.md#the-mail-an-app-sends)). Neither is offered where it does not: the routes above refuse
(`this app mails no links`), and a page's `sign_in()` shows no way to ask for a password.

What an unchecked account may not do is the app's to say. An endpoint asks
`address_checked()`, imported from `stdjac`:

```jac
import from stdjac { address_checked }

def:prot publish(text: str) -> str {
    if not address_checked() {
        return "check your address first: follow the link mailed to it";
    }
    return "published";
}
```

- **It is true** where the caller's address was checked, where another service vouches for them
  (an account made through GitHub or Google), and also **where the app checks no addresses**, since
  there is nothing an account could do about it there. So it says whether the app may ask more of
  the caller, never that someone checked an address. It is false for a call no one signed in
  made.
- **`GET /__jac/auth/me` tells the two apart:** `checked` is what the plugin says of the address,
  and `mails` whether it checks addresses at all. A page or a command says "check your address"
  only where `mails` is true.

**A link** is the app's address, a path, and a token in its fragment:
`https://example.org/__jac/auth/check#<64 hex digits>`, or `.../reset#...`. A request never
carries a fragment, so the token reaches no server's log and no other site. The page the link
opens is the app's, the same for every plugin:

- **At `/__jac/auth/check`** it says what the link is for and has one button, `Check my address`.
  The address is checked by that click and never as the page opens, so a program that opens the
  links in mail to look at them checks no one's address.
- **At `/__jac/auth/reset`** it asks for a new password and sets it. The person is then signed in
  there, and every other session of the account has ended.
- **Both are sent with the device page's headers**: never in another site's frame, loading
  nothing but the app's own script and style, and kept by no cache
  ([The sign-in pages](#the-sign-in-pages)).

**An account with no address** (one made before the app mailed) gives itself one with
`POST /__jac/auth/check/mail` and `{"address": ...}`, which is mailed a link like any other.

### The sign-in pages

The pages at `/__jac/auth/` (the device page, the two a mailed link opens, and the one a caller
comes back to from another service) are stdjac's browser space `signing`, written in Jac on the
`dom` `ui` plugin ([A package's browser spaces](archwire.md#a-packages-browser-spaces)). Every
app whose program serves builds it and carries it inside its program, and serves it at
`/__jac/auth/` as it serves a space of its own: the auth routes above answer first, and a `GET` of
any other path under `/__jac/auth/` is the space's, its document for each of its routes
(`/device`, `/check`, `/reset`, and `/<action>`, the way back) and 404 for any other path. The
pages sign in by the runtime's session functions ([above](#in-a-page)), as any page
may; none holds a token itself.

Each file of the space is sent with:

| Header | Value |
|---|---|
| `Content-Security-Policy` | `default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'` |
| `X-Frame-Options` | `DENY` |
| `Referrer-Policy` | `no-referrer` |
| `Cache-Control` | `no-store` |
| `X-Content-Type-Options` | `nosniff` |

No script or style is written into the pages' markup, so the policy allows only the app's own
files; none is ever in another site's frame; the address of the way back, which carries another
service's `code` and `state`, is sent to no other site and kept by no cache; and a mailed link's
token, in the address's fragment, is read by the page alone and reaches no server. After signing in
the page goes back only to a path of the app's own origin.
