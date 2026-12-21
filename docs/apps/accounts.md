---
description: The accounts plugin, the standard auth plugin - usernames, passwords, tokens and their limits, its settings and auth's (sessions, registration, email), signing in through GitHub and through Google, and the mail an app sends through the smtp plugin.
keywords: accounts, accounts plugin, register, login, username, password, [auth], [auth.accounts], session_seconds, registration, email_required, JAC_AUTH_ORIGIN, Google, OAuth, SSO_GITHUB_CLIENT_ID, SSO_GOOGLE_CLIENT_ID, mail, JAC_MAIL_HOST, SMTP_PASSWORD
---
# The accounts plugin

What signing in is, in a page and at the app's routes, is on [Signing in](signing-in.md). This
page is the standard `auth` plugin's: what it keeps, its settings, the services it signs a caller
in through, and the mail it sends.

`accounts`, the standard plugin, keeps accounts of a username and a password. Its actions are
`register` and `login`:

```sh
curl -X POST http://127.0.0.1:8000/__jac/auth/register \
    -d '{"username": "amy", "email": "amy@example.com", "password": "longenough"}'
```

```text
{"ok": true, "data": {"user": "amy", "token": "<64 hex digits>"}}
```

```sh
curl -X POST http://127.0.0.1:8000/__jac/spawn/api/notes/MyNotes -H "Authorization: Bearer <token>"
```

- **A username** is 3 to 32 of `a-z`, `0-9`, `.`, `_` and `-`, starting with a letter or a digit,
  compared lowercased, unless the project's `username` says otherwise. Whatever it says, a
  username is never empty and never holds `@` or `:`, so it is never an email address, which
  `login` also takes, nor the name of an account another service vouches for (`github:<id>`).
- **A password** has at least 8 characters. It is kept as a salted PBKDF2-HMAC-SHA256 hash.
- **A token** is 32 random bytes in hex. The plugin keeps only its SHA-256.
- **An email**, when given, must be an email address (`that isn't an email address`).
- **A refusal** says what is wrong: `that username or email is taken`,
  `incorrect username or password` (the same for a wrong password and an unknown account).
- **Attempts are limited** in each 15 minutes, by the project's limits: 5 sign-ins for one
  username from one client address, 30 sign-ins from one client address, 10 registrations from
  one client address. Each number, and the 15 minutes, is a setting, below.
- **Where the app mails,** an account is made only with an address, and a link that checks it is
  mailed as it is made. A check link lasts a day, and a link that sets a password an hour; each
  is followed once, and the plugin keeps only its token's SHA-256. Following a reset link ends
  every session the account had and drops its other links, and checks its address too.
- **What is mailed is limited too:** 3 links to one account in each 15 minutes (a password's link
  past that is not mailed, and the caller is told the same), 10 asks for a password's link from
  one client address, and 30 links followed from one client address. A name no account has is
  answered as one that has an account is, though registering says which addresses are taken.
- **A program that shows no page** waits ten minutes to be signed in, and asks every two seconds.
  Its code is eight letters in two halves (`WRQB-NRZQ`), of twenty that are not taken for one
  another, and is given in either case, with or without the hyphen. 30 programs may begin from
  one client address in each 15 minutes, and one account may answer 10 codes
  (`too many attempts: try again later`). The plugin keeps the SHA-256 of a program's secret.

Its settings are `auth`'s, which every `auth` plugin is given and a project writes in `[auth]`,
and its own, in `[auth.accounts]`
([An abstraction's settings](plugins.md#an-abstractions-settings)):

```toml
[auth]
registration = false
email_required = true

[auth.accounts]
rounds = 1200000
username = "[a-z0-9_]{3,20}"
username_rule = "a username is 3 to 20 letters, digits or '_'"
login_per_user = 20
```

| Setting | Type | Default | Meaning |
|---|---|---|---|
| `path` | `str` | `accounts.db` in the app's data directory | The plugin's: the SQLite file |
| `rounds` | `int` | `600000` | The plugin's: the rounds of a password's hash, for a password set from now on |
| `username` | `str` | `"[a-z0-9][a-z0-9._-]{2,31}"` | The plugin's: the regular expression a new username matches whole, after it is lowercased, so an uppercase letter in it matches nothing. An empty name, and one with `@` or `:`, is refused whatever it says. One that is not a regular expression, or that matches an empty name, stops the program as it starts |
| `username_rule` | `str` | `"a username is 3 to 32 letters, digits, '.', '_' or '-', starting with a letter or a digit"` | The plugin's: the refusal a name `username` does not match is given. An empty one stops the program as it starts |
| `login_per_user` | `int` | `5` | The plugin's: sign-ins for one username from one client address in each `limit_seconds` |
| `login_per_client` | `int` | `30` | The plugin's: sign-ins from one client address in each `limit_seconds`, counted apart for each way: by password, through GitHub, through Google |
| `register_per_client` | `int` | `10` | The plugin's: registrations from one client address in each `limit_seconds` |
| `limit_seconds` | `int` | `900` | The plugin's: the window the three limits above count over. The limits on a program's sign-in by code and on mailed links keep their 15 minutes. A limit or window below 1 stops the program as it starts |

`auth`'s, `auth.contract.AuthSettings`:

| Setting | Type | Default | Meaning |
|---|---|---|---|
| `session_seconds` | `float` | `604800.0`, a week | How long a session lasts |
| `local_users` | `bool` | `false` | An app in a window of its own takes the people at its machine as its users, by a name each gives and no password ([Desktop apps](desktop.md#local-users)) |
| `email_required` | `bool` | `false` | An account is made only with an email address (`an account needs an email address`), as it is wherever the app mails |
| `registration` | `bool` | `true` | One the app does not know may make themselves an account, by registering or by signing in through GitHub or Google for the first time. With `false` the sign-in form offers no `register`, and each is refused (`this app makes no new accounts: ask whoever runs it for one`): the accounts are the ones there are |
| `github_id`, `github_secret` | `Secret` | The variables `SSO_GITHUB_CLIENT_ID` and `SSO_GITHUB_CLIENT_SECRET` | A GitHub OAuth app's client ID and secret, below |
| `github`, `github_api` | `str` | `https://github.com`, `https://api.github.com` | Where GitHub is, and its API: others for GitHub Enterprise |
| `google_id`, `google_secret` | `Secret` | The variables `SSO_GOOGLE_CLIENT_ID` and `SSO_GOOGLE_CLIENT_SECRET` | A Google OAuth client's ID and secret, below |
| `google`, `google_api` | `str` | `https://accounts.google.com`, `https://oauth2.googleapis.com` | Where Google signs a caller in, and where its tokens are had |
| `origin` | `str` | `""` | Where callers reach the app (`https://example.org`): what another service sends them back to, and what a mailed link names. Without it, nothing is mailed and Google is not offered |

Accounts are one server's: the file is, and so is the key that signs a sign-in through GitHub or
Google.
All of the above but the file is the library `accountbook`'s, which a plugin that keeps accounts
where several servers reach them is built on
([Plugins](plugins.md#what-a-plugin-imports)): such a plugin is given `auth`'s settings as this one
is, and has `rounds`, `username`, `username_rule` and the limits too.

## Signing in through GitHub

Where the program runs with a GitHub OAuth app's client ID and secret, the plugin offers a third
action, `github`, and a page's `sign_in()` shows it as `Continue with GitHub`. There is no code of
the project's:

```sh
SSO_GITHUB_CLIENT_ID=<id> SSO_GITHUB_CLIENT_SECRET=<secret> dist/api-linux-x86_64
```

- **The OAuth app's callback** is `<the app's address>/__jac/auth/github`. With `origin` set, the
  plugin names that address to GitHub itself, which an OAuth app registered at the site's root
  allows. Without it, GitHub sends callers to the callback the OAuth app registers.
- **The account** is GitHub's user: its user ID is `github:<GitHub's ID for the user>`, which
  does not change when they rename themselves, and the session's `name` is their login there.
  It is not the account of a username that happens to be the same.
- **The caller who left is the one signed in.** The page keeps a verifier, GitHub is given its
  hash as the caller leaves and the verifier when they are back (PKCE), and the `state` they
  carry is signed over it and lasts 10 minutes. A link to the way back, opened in another
  browser, signs no one in (`this sign-in was not begun here: try again`).
- **Attempts are limited** to 30 in each 15 minutes from one client address, by the settings
  that limit sign-ins by password (`login_per_client`, `limit_seconds`).
- Neither value is written in `jac.toml` or kept in the program
  ([Plugins](plugins.md#secrets)). `JAC_AUTH_GITHUB_ID` and `JAC_AUTH_GITHUB_SECRET`, when set,
  are read in their place.

## Signing in through Google

Where the program runs with a Google OAuth client's ID and secret, and `origin` says where the app
is reached, the plugin offers the action `google`, which `sign_in()` shows as
`Continue with Google`:

```sh
SSO_GOOGLE_CLIENT_ID=<id> SSO_GOOGLE_CLIENT_SECRET=<secret> JAC_AUTH_ORIGIN=https://example.org \
    dist/api-linux-x86_64
```

- **The client's redirect URI** is `<origin>/__jac/auth/google`, which Google is told and holds to
  the ones the client registers. Google has no callback of its own to fall back on, so with no
  `origin` it is not offered.
- **The account** is the Google account: its user ID is `google:<Google's ID for the person>`,
  which stays when they change their address, and the session's `name` is their address. It is
  not the account of a username, nor one GitHub vouches for, with the same address: nothing joins
  accounts by their address.
- **The caller who left is the one signed in,** as with GitHub: a verifier the page keeps, its
  hash given to Google (PKCE), and a `state` signed over it that lasts 10 minutes.
- **Who they are is the ID token** Google's token endpoint gives for the code: read straight from
  Google over TLS, which stands for its signature, and held to this client, to Google as its
  issuer and to its time.
- **Attempts are limited** to 30 in each 15 minutes from one client address, by the settings
  that limit sign-ins by password (`login_per_client`, `limit_seconds`).

A sign-in through a service this plugin does not offer is another auth plugin, again with no code
in the project.

## The mail an app sends

What sends an app's mail is the project's `mail` plugin ([Plugins](plugins.md)). No source names
it: the `auth` plugin mails its links through it. The standard one, `smtp`, hands each letter to
an SMTP server, which every provider of mail runs:

```sh
JAC_MAIL_HOST=smtp.example.org JAC_MAIL_SENDER='Example <no-reply@example.org>' \
    JAC_MAIL_USER=apikey SMTP_PASSWORD=<password> JAC_AUTH_ORIGIN=https://example.org \
    dist/api-linux-x86_64
```

| Setting | Type | Default | Meaning |
|---|---|---|---|
| `host` | `str` | `""` | The SMTP server. With none, the app sends no mail |
| `port` | `int` | `587` | Its port |
| `sender` | `str` | `""` | Whom the mail is from, as its `From` says. With no one, the app sends no mail |
| `user` | `str` | `""` | Whom the server knows the app as, `""` for one that asks no one |
| `password` | `Secret` | The variable `SMTP_PASSWORD` | Their password |
| `starttls` | `bool` | `true` | Whether the connection is made private (STARTTLS) before anything is said on it: false only where the mail crosses no network to the server |

- **A letter is one connection,** and one the server does not take is not tried again. The app
  says why on its standard error, and the caller is told nothing different: a person who gets no
  mail asks for another link.
- **A letter is plain text,** two lines and the link, in the accounts plugin's own words.
