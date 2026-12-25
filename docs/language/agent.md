---
description: A `by` function answered by a coding agent (Claude Code, Codex, Gemini, opencode) - `Agent` from stdjac, given the agent's command and folder as an `AgentSpec`, answers with a typed result, asks before it uses its tools (`allow`), has its answer checked (`check`), keeps sessions by `key`, is watched and stopped as it works; and the `agent` abstraction's plugin, reached over the Agent Client Protocol.
keywords: Agent, AgentSpec, Approval, NotSignedIn, ByMisfit, ACP, Agent Client Protocol, Claude Code, Codex, opencode, allow, coding agent answers, session_id, tell
---
# A coding agent's answer: `Agent`

A `by` function can be answered by a coding agent: Claude Code, Codex, Gemini, opencode or
any other that speaks the [Agent Client Protocol](https://agentclientprotocol.com). A
[model](llm.md) answers one request at a time, and `llm` runs the rounds of tool calls
between them. An agent is handed the whole task: it plans, uses tools of its own (it reads
and edits files, runs commands, searches the web), and answers when it is done. The function
is declared as it is for a model, and what it gives is decoded and checked in the same way.

A native space runs the agent, as a program beside its own. In a space of any other host,
`Agent` is refused where it is imported (E5090): call an endpoint of the app's native space
that has the `by Agent(...)`.

```jac
import from stdjac { Agent, AgentSpec, Approval, ByError }

obj Coder(Agent) {
    override def allow(ask: Approval) -> bool {
        print("asked to:", ask.tool);
        return ask.kind in ["read", "search", "edit"];
    }
}

obj Fix {
    has summary: str,
        files: list[str];
}

sem Fix.summary = "What was wrong and what changed, in two sentences.";
sem Fix.files = "The path of each file that changed.";

def fix(problem: str, spec: AgentSpec) -> Fix by Coder(spec=spec, model="sonnet");

sem fix = "Fix the problem in the project in the current directory.";

with entry {
    try {
        done = fix(
            "The README links to a page that is gone.",
            AgentSpec(command=["claude-agent-acp"], dir="."),
        );
        print(done.summary, done.files);
    } except ByError as e {
        print("not fixed:", e);
    }
}
```

The agent's program is started where the call runs, by its `command`, and signs in as itself:
its own subscription or API key is what is used.

`spec` is a parameter given whole to the answerer, so it is not sent to the agent
([A parameter the answerer takes whole](by-and-sem.md#a-parameter-the-answerer-takes-whole)).

## Which agent, and where

| `AgentSpec` field | Type | Default | Meaning |
|---|---|---|---|
| `command` | `list[str]` | `[agent.acp] command` | The agent's program and its arguments. It speaks the Agent Client Protocol on its standard input and output |
| `dir` | `str` | a new temporary directory | The directory the agent works in. It must exist, and a relative one is from the directory the program is started in |
| `env` | `dict[str, str] \| None` | the program's own environment | The whole environment of the agent's program |

A program for one agent names it in `jac.toml`, and gives no `command`:

```toml
[agent.acp]
command = ["claude-agent-acp"]
```

An agent named nowhere raises `ByError`. Objects with an equal `AgentSpec` share one running
program, which ends when `close()` is called or the program that started it ends.

## What an `Agent` is given

| Parameter | Default | Meaning |
|---|---|---|
| `spec: AgentSpec` | `AgentSpec()` | Which agent, and where it works |
| `key: str` | one of its own | The name of its session ([Sessions](#sessions)) |
| `session: str` | `""` | An earlier session's ID, to continue it |
| `model: str` | the agent's | The agent's name for one of its models (`sonnet`). One it does not have raises `ByError` |
| `effort: Effort` | `Effort.DEFAULT` | How hard the agent is to think. One it does not have is passed over |
| `seconds: float` | 0, no limit | The most time one task may take |
| `tools: list[ByTool]` | none | Functions of the program the agent may call ([below](#the-programs-tools)) |
| `needs_tools: bool` | `True` | Whether the task can't be done without `tools`. An agent that can't be given them raises `ByError`, or with `False` works without them |
| `system_prompt: str` | `""` | Said to the agent before the task, beside the `sem` strings |
| `max_output_retries: int` | 1 | How often a reply that does not fit is sent back |

A `File` among the arguments is shown to the agent. Which types it reads is the agent's to
say, and one it does not read raises `ByError`.

[`on_usage`](llm.md#what-a-call-used) hears one `ByUsage` for each task, not for each request
the agent makes. Its `cost` is what the agent reports, `None` where it reports none.

## The agent's own tools: `allow`

An agent asks before it does some things. `allow` is that question, a method a class
overrides. It is given an `Approval` and answers `True` or `False`:

| Field | Holds |
|---|---|
| `tool: str` | What the agent wants to do, in its words: often the command itself |
| `kind: str` | `read`, `edit`, `delete`, `move`, `search`, `execute`, `fetch` or `other`, as the agent says |
| `args: dict[str, any]` | The tool's arguments, by the agent's names for them |
| `paths: list[str]` | The files the agent says it touches. Empty where it names none: `args` may still hold one |
| `call_id: str` | The `call_id` of its `TOOL_CALL` event, whose `args` may hold less than these |

`Agent` answers no, and so does an `allow` that raises. It is called on the thread that made
the call. For a stream, that is while the program waits for the next event, so a program that
stops reading leaves the agent waiting for its answer.

**`allow` is not a sandbox.** The agent decides when to ask. Claude Code runs a harmless
command such as `ls`, and reads the files of `dir`, without asking, and an agent set to ask
nothing never calls `allow`. The agent runs as the user the program runs as, and can reach
what that user can. A program that takes tasks from people it does not trust runs in a
container, or on a machine of its own.

## An answer that is wrong: `check`

A reply that is not JSON of the result's type is sent back to the agent with the reason, up to
`max_output_retries` times. `check(result)` adds the program's own rules to the type's: it is
given the decoded result, and raises `ValueError` where the result is wrong. What it says is
what the agent is told.

```jac
import from stdjac { Agent }

obj Title {
    has text: str;
}

obj Editor(Agent) {
    override def check(result: any) {
        if isinstance(result, Title) and len(result.text) > 60 {
            raise ValueError("text is longer than 60 characters");
        }
    }
}

def titled(article: str) -> Title by Editor(max_output_retries=2);
```

A reply that never fits raises `ByMisfit`, a `ByError` whose `why` is what was wrong with the
last one. `LLM` has the same `check`.

## The program's tools

`tools=[...]` is what it is for a model: functions with a `sem`
([Tools](by-and-sem.md)). The agent is given them beside its own.

- **A tool runs in the program,** on the thread that made the call, and one at a time,
  `@reads` or not.
- **A tool of the program is not asked about.** `allow` is for tools the program did not write.
- **A tool declared `@reads`** ([Tools that only read](by-and-sem.md#tools-that-only-read-reads))
  is offered as one that only reads, so an agent that reviews each call before it makes it can
  leave that one out. Codex takes several seconds over each review.
- **A tool that raises** gives the agent its failure, and the task goes on.
- **A session keeps the tools it began with.** Another list under the same `key` raises
  `ByError`, until `reset()` begins a new session.

The agent reaches the tools through a server the program runs on `127.0.0.1`, with a key made
for each session.

## Sessions

`key` names a conversation. Calls with one `key` are one session, whichever functions they are
of and on whichever thread each is made, and two keys share nothing. An `Agent` made without
one is given a key of its own, and its session is forgotten when the call ends.

```jac
import from stdjac { Agent, ByEvent }

def reply(message: str, chat: str) -> Iterator[ByEvent] by Agent(key=chat);
```

Two calls with one `key` at once are made one after the other. Who may use a `key` is for the
program to check, as it is for any ID a caller sends.

| Method | What it does |
|---|---|
| `connect()` | Starts the agent and its session before the first task, which is then quicker |
| `session_id()` | The session's ID, once it has begun. `Agent(key=chat, session=kept)` continues it after the program is started again, where the agent can load a session |
| `reset()` | Forgets the session. The next call begins a new one |
| `models()` | The models the agent offers, each an ID and a name, once its session has begun |
| `close()` | Ends the agent's program. The next task starts it again |

An agent program that ends in the middle of a task raises `ByError`. The next call starts it
again, and continues the session where the agent can.

## Signing in

`NotSignedIn`, a `ByError`, is raised when the agent has no account to work with. Its `way`
names the sign-in the agent offers, or is `""`. `sign_in()` asks the agent to sign in, which
opens a browser on that machine and waits; `sign_in(by_key=True)` has the agent use the API
key in its environment. Each is `False` where the agent has no such way.

## Watching and stopping a task

A function that gives `Iterator[ByEvent]` streams what the agent does, in
[the events a model gives](by-and-sem.md) and two more: `THINKING`, a piece of what it says as
it thinks, and `PLAN`, the steps it means to take.

A typed result gives its caller no events. `saw(event)` is called with each of them but the
`DONE`, for either kind of function. It is where a program shows or logs what is done:

```jac
import from stdjac { Agent, ByEvent, ByEventKind }

obj Logged(Agent) {
    override def saw(event: ByEvent) {
        if event.kind == ByEventKind.TOOL_CALL {
            print("tool:", event.tool, event.args);
        }
    }
}

def answer(question: str) -> str by Logged();
```

`stop()` ends the task its object is making, from inside a loop that reads its stream or from
one of its tools. Another thread stops it by its `key`, with `Handle(key).stop()`, as it
[stops a model's call](llm.md#stopping-and-watching-a-call). `Handle(key).tell(text)` says
something more while a task runs. It is `False` when nothing runs, or when the agent takes
nothing in the middle of a task.

## A plugin of your own

`agent` is an [abstraction](../apps/plugins.md), and `acp` is its standard plugin. Another
implements `agent.contract.Worker`:

| Method | What it does |
|---|---|
| `open(host)` | Called once, before the first task. `host.settings` are the plugin's own |
| `work(task)` | Does a whole `Task` and gives its events: `TEXT`, `THINKING`, `PLAN`, `TOOL_CALL` and `TOOL_RESULT` as they come, a `USAGE`, and last a `DONE` whose `text` is the whole answer |
| `connect(task)` | Starts the agent and the task's session, and gives it nothing to do |
| `reads(spec)` | The files the agent reads, as a `Reads` |
| `session_of(key)`, `models(key)`, `forget(key)` | What the session of `key` is called, which models it offers, and its end |
| `sign_in(spec, by_key)`, `close(spec)` | Sign the agent in, and end its program |

stdjac decodes the answer's text, checks it and asks again when it does not fit, so `work` is
given the next prompt on the same session.

| `Task` field | Holds |
|---|---|
| `name`, `system`, `prompt` | The function's name, its instructions, and its arguments as JSON |
| `spec`, `key`, `session` | Which agent, which session, and the ID of one to continue, or `""` |
| `model`, `effort`, `seconds` | What the call asks for; `""`, `Effort.DEFAULT` and 0 are the agent's own choice |
| `files: list[Part]` | The files among the arguments, as `MEDIA` parts, each after a `TEXT` part that names it |
| `needs_tools` | Whether to raise `ByError` for an agent that can't be given `tools`, or to have it work without them |
| `tools: list[OfferedTool]`, `run` | The program's tools, each with its `name`, `doc`, `schema` and whether it only `reads`, and the function that runs one: `run(name, args_json)` gives its text, whether it failed, and its files. It is called on the thread that reads `work` |
| `allow` | Called with an `Approval` when the agent asks to use a tool of its own |
| `running: Running` | How `work` hears that the task is stopped or told something more |

## See also

- [By and sem](by-and-sem.md): `by`, `sem`, tools, `@reads`, a `by` function that streams.
- [Asking a model: `llm`](llm.md): the same function answered by a language model.
- [`neojac agent`](../reference/commands.md): the agents `neojac code` works with. A program's
  own `Agent` does not use that list.
