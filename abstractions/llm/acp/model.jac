"""An `llm` worker: a coding agent over the Agent Client Protocol, a session per `LLM`.

One agent program serves a class's tables. Each `LLM` object asking it gets a session
of its own, which later tasks from that object continue. The agent's updates become
events, what it asks before it acts is put to the object's `allow`, and what it reports
spending becomes usage.
"""

import json;
import os;
import queue;
import subprocess;
import tempfile;
import threading;
import time;
import from common.contract { Host }
import from llm.contract {
    Approval,
    ByEnd,
    ByError,
    ByEvent,
    ByEventKind,
    ByUsage,
    ModelRequest,
    Reads,
    Model,
    Task,
}

def chosen_agent -> list[str];
def text_of(content: any) -> str;
def pick_option(options: list[any], allow: bool) -> str;
def tokens_of(result: dict[str, any]) -> list[int];

obj Session {
    has id: str,
        told: str = "",
        events: any = None,
        approve: any = None,
        busy: any = None,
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
        sessions: dict[str, Session] postinit,
        owners: dict[str, str] postinit,
        lost: dict[str, str] postinit;

    def postinit;
    def open(host: dyn Host);
    def start;
    def session_for(task: Task) -> Session;
    def send(method: str, params: dict[str, any]) -> int;
    def await_answer(n: int, secs: float) -> dict[str, any];
    def call(method: str, params: dict[str, any], secs: float) -> dict[str, any];
    def write(msg: dict[str, any]) -> bool;
    def read;
    def drain;
    def answer(msg: dict[str, any]);
    def update(params: dict[str, any]);
    def why -> str;

    def ask(request: ModelRequest) -> Iterator[ByEvent];
    def does_tasks -> bool;
    def work(task: Task) -> Iterator[ByEvent];
    def stop(owner: str);
    def forget(owner: str);
    def session_of(owner: str) -> str;
    def reads -> Reads;
}
