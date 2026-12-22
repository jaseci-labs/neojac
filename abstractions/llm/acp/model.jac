"""An `llm` worker: a coding agent over the Agent Client Protocol, a session per `LLM`.

One agent program serves a class's tables. Each `LLM` object asking it gets a session
of its own, which later tasks from that object continue. The agent's updates become
events, what it asks before it acts is put to the object's `allow`, and what it reports
spending becomes usage.
"""

import base64;
import json;
import os;
import queue;
import secrets;
import shutil;
import subprocess;
import sys;
import tempfile;
import threading;
import time;
import from http.server { BaseHTTPRequestHandler, ThreadingHTTPServer }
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

obj Turn {
    has asked: list[int],
        open: bool = True,
        stopping: bool = False;
}

obj Tool {
    has name: str = "",
        kind: str = "",
        title: str = "",
        args: dict[str, any] = {},
        ours: bool = False,
        shown: bool = False,
        done: bool = False;
}

obj Wanted {
    has name: str,
        raw: str,
        done: any,
        text: str = "",
        failed: bool = False,
        parts: list[Part] = [],
        left: bool = False;
}

obj Shelf {
    has tools: list[ModelTool],
        key: str,
        events: any = None;
}

glob shelves: dict[str, Shelf] = {},
     door_lock: any = threading.Lock(),
     door: list[int] = [];

obj Door(BaseHTTPRequestHandler) {
    def do_POST;
    def do_GET;
    def log_message(format: str, *args: any);
    def say(code: int, body: str);
    def run_tool(shelf: Shelf, msg: dict[str, any]);
}

def door_port -> int;
def served(shelf: Shelf, msg: dict[str, any]) -> dict[str, any];
def tool_reply(
    shelf: Shelf, name: str, args: any, beat: Callable[[], None]
) -> dict[str, any];
def blocks_of(parts: list[Part]) -> list[dict[str, any]];
def is_own(shelf: Shelf | None, u: dict[str, any], by_title: bool) -> bool;

obj Session {
    has id: str,
        shelf: Shelf | None = None,
        told: str = "",
        events: any = None,
        approve: any = None,
        busy: any = None,
        turn: Turn | None = None,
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

    has proc: any postinit,
        lock: any postinit,
        cond: any postinit,
        next_id: int postinit,
        answers: dict[int, any] postinit,
        alive: bool postinit,
        tail: list[str] postinit,
        where: str postinit,
        loads: bool postinit,
        queues: bool postinit,
        http: bool postinit,
        shows: dict[str, any] postinit,
        ways: list[any] postinit,
        by_key: str postinit,
        sessions: dict[str, Session] postinit,
        owners: dict[str, str] postinit,
        lost: dict[str, str] postinit;

    def postinit;
    def open(host: dyn Host);
    def start;
    def ready;
    def session_for(task: Task) -> Session;
    def shelf_for(task: Task) -> Shelf | None;
    def drop(s: Session);
    def tune(s: Session, task: Task);
    def post(n: int, method: str, params: dict[str, any]);
    def notify(method: str, params: dict[str, any]) -> bool;
    def send(method: str, params: dict[str, any]) -> int;
    def await_answer(n: int, secs: float) -> dict[str, any];
    def call(method: str, params: dict[str, any], secs: float) -> dict[str, any];
    def write(msg: dict[str, any]) -> bool;
    def read(proc: any);
    def drain(proc: any);
    def end(proc: any);
    def answers_of(turn: Turn) -> list[dict[str, any]];
    def answer(msg: dict[str, any]);
    def update(params: dict[str, any]);
    def step(s: Session, u: dict[str, any]);
    def why -> str;

    def ask(request: ModelRequest) -> Iterator[ByEvent];
    def does_tasks -> bool;
    def work(task: Task) -> Iterator[ByEvent];
    def connect(task: Task);
    def tell(owner: str, text: str) -> bool;
    def stop(owner: str);
    def forget(owner: str);
    def session_of(owner: str) -> str;
    def models(owner: str) -> list[tuple[str, str]];
    def sign_in(key: bool) -> bool;
    def close;
    def reads -> Reads;
}
