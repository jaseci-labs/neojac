"""An `llm` worker: a coding agent over the Agent Client Protocol, one warm session per class.

Its updates become events, and what it asks before it acts is put to the program's `approve`.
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

obj Acp(Model) {
    has command: list[str] = [],
        dir: str = "",
        mode: str = "default",
        timeout: int = 600;

    has proc: any postinit,
        lock: any postinit,
        cond: any postinit,
        next_id: int postinit,
        answers: dict[int, any] postinit,
        alive: bool postinit,
        tail: list[str] postinit,
        session: str postinit,
        sent_system: bool postinit,
        events: any postinit,
        approve: any postinit;

    def postinit;
    def open(host: dyn Host);
    def start;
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
    def reads -> Reads;
}
