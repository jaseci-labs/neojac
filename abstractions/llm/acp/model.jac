"""An `llm` worker: a coding agent over the Agent Client Protocol, a session per `LLM`.

One agent program serves a class's tables. Each `LLM` object asking it gets a session
of its own, which later tasks from that object continue. The agent's updates become
events, what it asks before it acts is put to the object's `allow`, and what it reports
spending becomes usage.
"""

import base64;
import json;
import os;
import secrets;
import shutil;
import subprocess;
import sys;
import tempfile;
import threading;
import time;
import from http.server { BaseHTTPRequestHandler, ThreadingHTTPServer }
import from queue { Empty, SimpleQueue }
import from threading { ConcurrentDict, ConcurrentList }
import from common.contract { Host }
import from llm.contract {
    Approval,
    ByEnd,
    ByError,
    ByEvent,
    ByEventKind,
    ByUsage,
    ModelRequest,
    NotSignedIn,
    Part,
    PartKind,
    Reads,
    Model,
    ModelTool,
    Task,
    begun,
    is_stopping,
    over,
    running_at,
}

def chosen_agent -> list[str];
def text_of(content: any) -> str;
def pick_option(options: list[any], allow: bool) -> str;
def tokens_of(result: dict[str, any]) -> list[int];
def output_of(update: dict[str, any]) -> str;
def option_of(options: list[any], category: str) -> dict[str, any];
def choices_of(option: dict[str, any]) -> list[tuple[str, str]];
def way_in(methods: list[any], key: bool) -> str;
def failure(who: str, reply: dict[str, any], ways: list[any]) -> ByError;

obj Tool {
    has name: str = "",
        kind: str = "",
        title: str = "",
        args: dict[str, any] = {},
        ours: bool = False,
        shown: bool = False,
        done: bool = False;
}

obj Line {
    has routes: ConcurrentDict[str, SimpleQueue[str]],
        wire: SimpleQueue[tuple[str, str, str]],
        tail: ConcurrentList[str],
        ending: threading.Event,
        gone: threading.Event,
        pid: int = 0;
}

glob tool_lists: ConcurrentDict[str, str] = ConcurrentDict[str, str](),
     tool_rooms: ConcurrentDict[str, SimpleQueue[str]] = ConcurrentDict[str, SimpleQueue[str]](),
     tool_waits: ConcurrentDict[str, SimpleQueue[str]] = ConcurrentDict[str, SimpleQueue[str]](),
     door_lock: threading.Lock = threading.Lock(),
     door: ConcurrentList[int] = ConcurrentList[int]();

def queue_at(
    of: ConcurrentDict[str, SimpleQueue[str]], key: str, take: bool = False
) -> SimpleQueue[str] | None;
def note(tail: ConcurrentList[str], said: str);
def keep_agent(
    how: str,
    up: SimpleQueue[str],
    routes: ConcurrentDict[str, SimpleQueue[str]],
    wire: SimpleQueue[tuple[str, str, str]],
    tail: ConcurrentList[str],
    ending: threading.Event,
    gone: threading.Event,
);
def read_agent(
    fd: int,
    routes: ConcurrentDict[str, SimpleQueue[str]],
    wire: SimpleQueue[tuple[str, str, str]],
    tail: ConcurrentList[str],
    ending: threading.Event,
);
def read_errors(fd: int, tail: ConcurrentList[str]);
def write_agent(
    fd: int,
    routes: ConcurrentDict[str, SimpleQueue[str]],
    wire: SimpleQueue[tuple[str, str, str]],
    ending: threading.Event,
);
def as_line(msg: dict[str, any]) -> str;
def permitted(options: any, allow: bool, stopping: bool) -> dict[str, any];

obj Door(BaseHTTPRequestHandler) {
    def do_POST;
    def do_GET;
    def log_message(format: str, *args: any);
    def say(code: int, body: str);
    def run_tool(key: str, msg: dict[str, any]);
}

def door_port -> int;
def serve_door(up: SimpleQueue[int]);
def served(listed: str, msg: dict[str, any]) -> dict[str, any];
def tool_reply(key: str, name: str, args: any, beat: Callable[[], None]) -> str;
def tool_result(text: str, failed: bool, parts: list[Part] = []) -> str;
def blocks_of(parts: list[Part]) -> list[dict[str, any]];
def is_own(names: list[str], u: dict[str, any], by_title: bool) -> bool;

obj Session {
    has id: str,
        line: Line,
        inbox: SimpleQueue[str],
        busy: threading.Lock,
        offers: list[str] = [],
        shelf: str = "",
        told: str = "",
        tools: dict[str, Tool] = {},
        options: list[any] = [],
        cost: float = 0.0,
        model: str = "";
}

obj Acp(Model) {
    has command: list[str] = [],
        dir: str = "",
        mode: str = "default",
        timeout: int = 600,
        env: dict[str, str] = {};

    has line: Line | None postinit,
        lock: threading.RLock postinit,
        next_id: int postinit,
        where: str postinit,
        loads: bool postinit,
        queues: bool postinit,
        http: bool postinit,
        shows: dict[str, any] postinit,
        ways: list[any] postinit,
        by_key: str postinit,
        sessions: dict[str, Session] postinit,
        gates: dict[str, threading.Lock] postinit,
        lost: dict[str, str] postinit;

    def postinit;
    def open(host: dyn Host);
    def start -> Line;
    def ready -> Line;
    def leave;
    def session_for(task: Task) -> Session;
    def open_session(task: Task) -> Session;
    def shelve(task: Task) -> str;
    def tune(s: Session, task: Task);
    def send(
        line: Line, method: str, params: dict[str, any], to: SimpleQueue[str]
    ) -> int;
    def call(
        line: Line, method: str, params: dict[str, any], secs: float
    ) -> dict[str, any];
    def heard(s: Session, u: dict[str, any]) -> list[ByEvent];
    def step(s: Session, u: dict[str, any]) -> list[ByEvent];
    def answer(s: Session, msg: dict[str, any], approve: any, stopping: bool);
    def next_line(s: Session, end: float) -> str | None;
    def quiet(s: Session);
    def session_at(owner: str) -> Session | None;

    def ask(request: ModelRequest) -> Iterator[ByEvent];
    def does_tasks -> bool;
    def work(task: Task) -> Iterator[ByEvent];
    def connect(task: Task);
    def forget(owner: str);
    def session_of(owner: str) -> str;
    def models(owner: str) -> list[tuple[str, str]];
    def sign_in(key: bool) -> bool;
    def close;
    def reads -> Reads;
}

def why(line: Line) -> str;
