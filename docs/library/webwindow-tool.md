---
description: How a tool shows a webwindow program's windows itself, as neojac code does in its App card - JAC_DEV_FRAMED, the lines of JSON the program and the tool say, the messages between a framed page and the tool, and what differs from a window of the desktop.
keywords: window shown by a tool, window in a frame, JAC_DEV_FRAMED
---
# Windows shown by a tool

This is for a tool that shows a program's windows, not for the program: a program that uses
[`webwindow`](webwindow.md) is written the same either way.

A program run where `JAC_DEV_FRAMED` is set opens no window on the desktop. The variable names a
tool that shows the program's windows itself, as
[`neojac code`](../toolchain/code.md#a-programs-windows) does in its App card: `<port>:<token>`,
a listener at `127.0.0.1` and the token the program sends it first, on a line of its own. The
program is the one that runs on a desktop. `open`, `run`, `later`, a window's menus, what it
hears, what its page says to it and `choose_directory` do what they do there, each carried by a
line of JSON.

| The program says | When |
|---|---|
| `{"window": <id>, "does": "shown", ...}` | A window opens, and again when what it says of the window changes. It says the window's `url`, `title`, `width`, `height`, `min_width`, `min_height`, `titled_by_page`, `page_bar` and `name`, its `menus` and the number of their layout (`laid`), its `zoom`, and whether it is in full screen (`full`), maximized (`large`) or minimized (`away`) |
| `{"window": <id>, "does": "gone"}` | The window closed |
| `{"window": <id>, "does": "front"}` | The window is brought to the front |
| `{"window": <id>, "does": "tell", "what": ..., "value": ...}` | `tell`: the tool gives it to the window's page |
| `{"window": <id>, "does": "act", "role": ...}` | A role that is the page's to act on: `undo`, `redo`, `cut`, `copy`, `paste`, `select-all`, `reload` |
| `{"asks": <n>, "does": "directory", "prompt": ..., "start": ..., "window": <id>}` | `choose_directory`, which waits for the answer. `start` is the directory it is to open in, empty for none. `window` is 0 where it is over none |

| The tool says | And the program |
|---|---|
| `{"window": <id>, "heard": "chosen", "laid": <n>, "at": [<menu>, <item>, ...]}` | Does what the item does when it is chosen from its menu. `at` is the item's place, a number for the menu and one for each menu below it, in the layout `laid` numbers. An item of a layout the window no longer has, one that is off and a gap are chosen by no one |
| `{"window": <id>, "heard": "act", "role": <role>}` | Acts on the role as `act` does: `close` asks the window, `quit` asks each |
| `{"window": <id>, "heard": "front"}` | Brings the window to the front, out of being minimized |
| `{"window": <id>, "heard": "said", "said": <text>}` | Hears what the window's page said to it, as JSON text ([A bar the page draws](webwindow.md#a-bar-the-page-draws)) |
| `{"asks": <n>, "answer": <path>}` | Returns the path from `choose_directory`, and `None` for `null` |

A menu is said as `{"title", "role", "items"}` and an item as `{"gap", "title", "role", "key",
"off", "checked", "items"}`, with the titles as they are read (no `&`), a role's own title and
key where the item gives none, and the key as `{"name", "mod", "shift", "alt", "ctrl"}`. Menus
laid again as they were are the layout they were.

The tool shows each window's page in a frame, and a page neojac compiled talks to what frames
it, by `postMessage`, each message an object under the key `webwindow`:

| | Says | For |
|---|---|---|
| The page | `{"does": "ready"}`, to any origin | That it is a page that hears its window. The tool answers with `hello`, and the page then talks to that origin alone |
| The tool | `{"does": "hello", "keys": [{"at", "key"}, ...], "laid": <n>, "driven": <bool>}` | The keys of the window's items, each with the item's place, again whenever the menus change |
| The tool | `{"does": "tell", "what": ..., "value": ...}` | The page's `webwindow` event, as in a window of the desktop |
| The tool | `{"does": "act", "role": ...}` | An edit the page makes where its keyboard is |
| The page | `{"does": "title", "title": ...}` | Its title, whenever it changes |
| The page | `{"does": "key", "at": [...], "laid": <n>}` | A key of an item, pressed in the page |
| The page | `{"does": "says", "said": <text>}` | What it says to its window (`webwindow-say`), as JSON text |
| The page | `{"does": "refused", "role": "paste"}` | That the browser gave it no clipboard to paste from |

What differs from a window of the desktop:

- **Nothing is dropped on the window:** `dropped` is never called.
- **A window with `page_bar` is told `bar` as on a desktop,** with the menus and the buttons
  for its page to draw, and the tool draws no bar of its own over it. `drag` moves nothing.
- **The system asks nothing and is told nothing:** `asked_to_open` gives no paths, and `lately`
  tells no one.
- **Where a window was is not kept.** A `name` is said to the tool, which places the window.
- **When the tool goes away** every window is gone, and `run` returns.
- **A tool that does not answer** is an `OSError` from `open`, as a desktop with no display is:
  `the tool that shows this program's windows does not answer`.
