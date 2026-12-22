"""The `llm` contract: `Model`, which answers a `ModelRequest` of messages and tools
with a stream of `ByEvent`s."""

import uuid;
import from queue { SimpleQueue }
import from threading { ConcurrentDict, Shared }
import from common.contract { Host }

enum Effort {
    DEFAULT = "",
    LOW = "low",
    MEDIUM = "medium",
    HIGH = "high",
}

enum PartKind {
    TEXT = "text",
    TOOL_CALL = "tool_use",
    TOOL_RESULT = "tool_result",
    KEPT = "kept",
    MEDIA = "media",
}

obj Part {
    has kind: PartKind,
        text: str = "",
        id: str = "",
        name: str = "",
        input: str = "",
        failed: bool = False,
        data: bytes = b"",
        ctype: str = "";
}

obj Message {
    has role: str,
        parts: list[Part] = [];
}

obj ModelTool {
    has name: str,
        doc: str,
        schema: dict[str, any];
}

obj ModelRequest {
    has system: str,
        messages: list[Message],
        tools: list[ModelTool] = [],
        result_schema: dict[str, any] | None = None,
        max_tokens: int = 4000,
        effort: Effort = Effort.DEFAULT,
        answer_now: bool = False,
        live: bool = False,
        model: str = "";
}

enum Stop {
    END = "end",
    TOOLS = "tools",
    MAX_TOKENS = "max_tokens",
    REFUSED = "refused",
}

obj ByUsage {
    has requests: int = 0,
        input_tokens: int = 0,
        output_tokens: int = 0,
        cache_read_tokens: int = 0,
        cache_write_tokens: int = 0,
        seconds: float = 0.0,
        model: str = "",
        cost: float | None = None;
    def add(more: ByUsage);
}

enum ByEventKind {
    TEXT = "text",
    TOOL_CALL = "tool_call",
    TOOL_RESULT = "tool_result",
    USAGE = "usage",
    DONE = "done",
    THINKING = "thinking",
    PLAN = "plan",
}

enum ByEnd {
    ANSWERED = "answered",
    STOPPED = "stopped",
    ROUNDS = "rounds",
    CUT = "cut",
}

obj ByEvent {
    has kind: ByEventKind,
        text: str = "",
        tool: str = "",
        call_id: str = "",
        args: dict[str, any] = {},
        result: str = "",
        tool_kind: str = "",
        failed: bool = False,
        usage: ByUsage | None = None,
        ended: ByEnd = ByEnd.ANSWERED,
        value: any = None;
}

obj ByError(Exception) {}

obj NotSignedIn(ByError) {
    has way: str = "";
}

obj ModelReply {
    has message: Message,
        stop: Stop = Stop.END,
        usage: ByUsage = ByUsage();
}

obj Reads {
    has kinds: dict[str, int] = {},
        most: int = 0,
        files: int = 0;
}

obj Approval {
    has tool: str,
        kind: str = "",
        args: dict[str, any] = {},
        call_id: str = "";
}

obj Task {
    has name: str,
        system: str,
        prompt: str,
        result_schema: dict[str, any] | None = None,
        live: bool = False,
        model: str = "",
        effort: Effort = Effort.DEFAULT,
        owner: str = "",
        call: str = "",
        resume: str = "",
        approve: any = None,
        tools: list[ModelTool] = [],
        run: any = None,
        files: list[Part] = [];
}

obj Model {
    def open(host: dyn Host) abst;
    def ask(request: ModelRequest) -> Iterator[ByEvent] abst;
    def reads -> Reads abst;

    def does_tasks -> bool;

    def work(task: Task) -> Iterator[ByEvent];

    def connect(task: Task);

    def forget(owner: str);

    def session_of(owner: str) -> str;

    def models(owner: str) -> list[tuple[str, str]];

    def sign_in(key: bool) -> bool;

    def close;
}

obj Running {
    has key: str,
        stopping: bool = False,
        hears: bool = False,
        told: int = 0,
        at: str = "",
        wire: SimpleQueue[tuple[str, str, str]] | None = None;
}

glob calls: ConcurrentDict[str, Shared[Running]] = ConcurrentDict[str, Shared[Running]]();

def begun(key: str) -> str;
def over(call: str);
def running_at(call: str) -> Shared[Running] | None;
def is_stopping(call: str) -> bool;

obj Handle {
    has key: str;

    def stop;
    def tell(text: str) -> bool;
}
