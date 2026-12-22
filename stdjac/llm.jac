"""`by llm()`: the model the bound `llm` plugin answers with, asked in rounds of tool
calls, with its usage reported."""

import json;
import threading;
import time;
import uuid;
import from llm.contract {
    Approval,
    ByEnd,
    ByError,
    ByEvent,
    ByEventKind,
    ByUsage,
    Effort,
    Handle,
    Message,
    Model,
    ModelReply,
    ModelRequest,
    ModelTool,
    NotSignedIn,
    Part,
    PartKind,
    Reads,
    Stop,
    Task,
    begun,
    is_stopping,
    over,
}

enum IterationAction {
    CONTINUE = "continue",
    ABORT_WITH_SUMMARY = "abort",
}

glob _models: dict[str, dyn Model] = {},
     _models_lock: threading.RLock = threading.RLock();

obj IterationContext {
    has iteration: int = 0,
        usage: ByUsage = ByUsage();
}

glob _usage_hooks: list[Callable[[ByUsage], None]] = [];
def on_usage(f: Callable[[ByUsage], None]);

obj LLM(By, ByStreams, ByChooser) {
    has max_tokens: int = 4000,
        effort: Effort = Effort.DEFAULT,
        max_react_iterations: int = 8,
        max_output_retries: int = 1,
        tools: list[ByTool] = [],
        on_iteration: any = None,
        system_prompt: str = "",
        conversation: list[Message] | None = None,
        select: any = 1,
        intent: str = "",
        model: str = "",
        session: str = "",
        key: str = "";

    def postinit;

    def invoke(call: ByCall) -> any;
    def stream(call: ByCall) -> Iterator[ByEvent];
    def choose(choice: ByChoice) -> list[int];
    def answer(call: ByCall, live: bool) -> Iterator[ByEvent];
    def rounds(
        call: ByCall, live: bool, asked: dyn Model, system: str, running: str
    ) -> Iterator[ByEvent];
    def run_tools(named: dict[str, ByTool], uses: list[Part]) -> list[tuple[Part, Shown
        | None]];
    def delegate(
        call: ByCall, live: bool, worker: dyn Model, system: str, running: str
    ) -> Iterator[ByEvent];
    def offered -> list[ModelTool];
    def halted(name: str, text: str, live: bool) -> ByEvent;
    def give(
        call: ByCall, worker: dyn Model, name: str, raw: str
    ) -> tuple[str, bool, list[Part]];
    def allow(ask: Approval) -> bool;
    def saw(event: ByEvent);
    def connect;
    def tell(text: str) -> bool;
    def stop;
    def reset;
    def close;
    def session_id -> str;
    def models -> list[tuple[str, str]];
    def sign_in(key: bool = False) -> bool;
}

def llm(
    max_tokens: int = 4000,
    effort: Effort = Effort.DEFAULT,
    max_output_retries: int = 1,
    tools: list[ByTool] = [],
    max_react_iterations: int = 8,
    on_iteration: any = None,
    system_prompt: str = "",
    conversation: list[Message] | None = None,
    select: any = 1,
    intent: str = "",
    model: str = "",
) -> LLM;
def model_of(asker: LLM) -> dyn Model;
def kind_most(kinds: dict[str, int], ctype: str) -> int;
def shown_files(call: ByCall, reads: Reads, names: list[str]) -> list[Part];
def kept_message(m: Message) -> Message;
def opens_turn(m: Message) -> bool;
def latest_turns(history: list[Message], most: int) -> list[Message];
def tool_args(raw: str) -> any;
def run_tool(tool: &ByTool, call_id: str, raw: str) -> tuple[Part, Shown | None];
def last_json(text: str) -> any;
