impl chosen_agent -> list[str] {
    try {
        out = subprocess.run(
            ["neojac", "agent", "--json"], capture_output=True, text=True, timeout=30
        );
        got = json.loads(out.stdout);
        for a in got.get("agents", []) {
            if a.get("name") == got.get("chosen") and a.get("command", "") != "" {
                return [str(a["command"])];
            }
        }
    } except Exception {}
    raise ByError(
        "[llm acp] no agent: give `command` in its table, or add one with `neojac agent add`"
    );
}

impl text_of(content: any) -> str {
    if isinstance(content, dict) {
        if content.get("type") == "text" {
            return str(content.get("text", ""));
        }
        if "content" in content {
            return text_of(content["content"]);
        }
        return "";
    }
    if isinstance(content, list) {
        return "".join([text_of(c) for c in content]);
    }
    return "";
}

impl pick_option(options: list[any], allow: bool) -> str {
    wanted = ["allow_once", "allow_always"] if allow else ["reject_once", "reject_always"];
    for kind in wanted {
        for o in options {
            if isinstance(o, dict) and o.get("kind") == kind {
                return str(o.get("optionId", ""));
            }
        }
    }
    return "";
}

impl Acp.postinit {
    self.proc = None;
    self.lock = threading.Lock();
    self.cond = threading.Condition();
    self.next_id = 0;
    self.answers = {};
    self.alive = False;
    self.tail = [];
    self.session = "";
    self.sent_system = False;
    self.events = None;
    self.approve = None;
}

impl Acp.open(host: dyn Host) {}

impl Acp.does_tasks -> bool {
    return True;
}

impl Acp.start {
    cmd = self.command if len(self.command) > 0 else chosen_agent();
    where = self.dir if self.dir != "" else tempfile.mkdtemp(prefix="neojac-acp-");
    where = os.path.abspath(os.path.expanduser(where));
    try {
        self.proc = subprocess.Popen(
            cmd,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            cwd=where,
            text=True,
            encoding="utf-8",
            errors="replace",
            bufsize=1,
        );
    } except (OSError, ValueError) as e {
        raise ByError("[llm acp] the agent did not start: " + str(e));
    }
    self.alive = True;
    threading.Thread(target=self.read, daemon=True).start();
    threading.Thread(target=self.drain, daemon=True).start();
    got = self.call(
        "initialize",
        {
            "protocolVersion": 1,
            "clientCapabilities": {
                "fs": {"readTextFile": False, "writeTextFile": False},
                "terminal": False,
            },
        },
        60.0,
    );
    if "error" in got {
        raise ByError("[llm acp] the agent did not start: " + self.why());
    }
    got = self.call("session/new", {"cwd": where, "mcpServers": []}, 60.0);
    if "error" in got {
        raise ByError("[llm acp] the agent opened no session: " + str(got["error"]));
    }
    self.session = str(got["result"]["sessionId"]);
    modes = got["result"].get("modes") or {};
    ids = [m.get("id") for m in modes.get("availableModes", [])];
    if self.mode != "" and self.mode in ids {
        self.call("session/set_mode", {"sessionId": self.session, "modeId": self.mode}, 30.0);
    }
}

impl Acp.write(msg: dict[str, any]) -> bool {
    line = json.dumps(msg, ensure_ascii=False) + "\n";
    with self.lock {
        try {
            self.proc.stdin.write(line);
            self.proc.stdin.flush();
            return True;
        } except (OSError, ValueError) {
            return False;
        }
    }
}

impl Acp.send(method: str, params: dict[str, any]) -> int {
    with self.cond {
        self.next_id += 1;
        n = self.next_id;
    }
    if not self.write({"jsonrpc": "2.0", "id": n, "method": method, "params": params}) {
        with self.cond {
            self.answers[n] = {"error": {"code": -1, "message": self.why()}};
            self.cond.notify_all();
        }
    }
    return n;
}

impl Acp.await_answer(n: int, secs: float) -> dict[str, any] {
    end = time.time() + secs;
    with self.cond {
        while n not in self.answers {
            if not self.alive {
                return {"error": {"code": -1, "message": self.why()}};
            }
            left = end - time.time();
            if left <= 0 {
                return {"error": {"code": -2, "message": "no answer in time"}};
            }
            self.cond.wait(min(left, 1.0));
        }
        return self.answers.pop(n);
    }
}

impl Acp.call(method: str, params: dict[str, any], secs: float) -> dict[str, any] {
    return self.await_answer(self.send(method, params), secs);
}

impl Acp.read {
    try {
        for line in self.proc.stdout {
            raw = line.strip();
            if raw == "" {
                continue;
            }
            try {
                msg = json.loads(raw);
            } except ValueError {
                self.tail = (self.tail + [raw[0:300]])[-8:];
                continue;
            }
            if not isinstance(msg, dict) {
                continue;
            }
            if "method" in msg and "id" in msg {
                threading.Thread(target=self.answer, args=(msg,), daemon=True).start();
            } elif msg.get("method") == "session/update" {
                self.update(msg.get("params") or {});
            } elif "id" in msg {
                with self.cond {
                    self.answers[msg["id"]] = msg;
                    self.cond.notify_all();
                }
            }
        }
    } except (OSError, ValueError) {}
    with self.cond {
        self.alive = False;
        self.cond.notify_all();
    }
}

impl Acp.drain {
    try {
        for line in self.proc.stderr {
            raw = line.strip();
            if raw != "" {
                self.tail = (self.tail + [raw[0:300]])[-8:];
            }
        }
    } except (OSError, ValueError) {}
}

impl Acp.update(params: dict[str, any]) {
    q = self.events;
    if q is None {
        return;
    }
    u = params.get("update") or {};
    what = u.get("sessionUpdate", "");
    if what == "agent_message_chunk" {
        q.put(ByEvent(kind=ByEventKind.TEXT, text=text_of(u.get("content"))));
    } elif what == "agent_thought_chunk" {
        q.put(ByEvent(kind=ByEventKind.THINKING, text=text_of(u.get("content"))));
    } elif what == "tool_call" {
        given = u.get("rawInput");
        q.put(
            ByEvent(
                kind=ByEventKind.TOOL_CALL,
                tool=str(u.get("title", "")),
                call_id=str(u.get("toolCallId", "")),
                args=given if isinstance(given, dict) else {},
            ),
        );
    } elif what == "tool_call_update" and u.get("status") in ["completed", "failed"] {
        q.put(
            ByEvent(
                kind=ByEventKind.TOOL_RESULT,
                tool=str(u.get("title", "") or ""),
                call_id=str(u.get("toolCallId", "")),
                result=text_of(u.get("content") or []) or str(u.get("status")),
            ),
        );
    } elif what == "plan" {
        steps = [str(e.get("content", "")) for e in u.get("entries", []) if isinstance(e, dict)];
        q.put(ByEvent(kind=ByEventKind.PLAN, text="\n".join(steps)));
    }
}

impl Acp.answer(msg: dict[str, any]) {
    method = str(msg.get("method", ""));
    if method != "session/request_permission" {
        self.write({
            "jsonrpc": "2.0",
            "id": msg["id"],
            "error": {"code": -32601, "message": "not offered: " + method},
        });
        return;
    }
    p = msg.get("params") or {};
    t = p.get("toolCall") or {};
    given = t.get("rawInput");
    asked = Approval(
        tool=str(t.get("title", "")),
        kind=str(t.get("kind", "")),
        args=given if isinstance(given, dict) else {},
        call_id=str(t.get("toolCallId", "")),
    );
    allow = False;
    rule = self.approve;
    if rule is not None {
        try {
            allow = bool(rule(asked));
        } except Exception as e {
            self.tail = (self.tail + ["approve failed: " + str(e)])[-8:];
        }
    }
    picked = pick_option(p.get("options", []), allow);
    outcome: dict[str, any] = {"outcome": "selected", "optionId": picked}
        if picked != ""
        else {"outcome": "cancelled"};
    self.write({"jsonrpc": "2.0", "id": msg["id"], "result": {"outcome": outcome}});
}

impl Acp.why -> str {
    for line in reversed(self.tail) {
        low = line.lower();
        if "error" in low or "fail" in low or "not " in low {
            return line;
        }
    }
    if len(self.tail) > 0 {
        return self.tail[-1];
    }
    return "it stopped answering";
}

impl Acp.ask(request: ModelRequest) -> Iterator[ByEvent] {
    raise ByError("[llm acp] an agent does whole tasks: it is asked through work(), not ask()");
}

impl Acp.work(task: Task) -> Iterator[ByEvent] {
    if self.proc is None or not self.alive {
        self.start();
    }
    said = task.prompt;
    if not self.sent_system {
        said = task.system + "\n\nThe arguments, as JSON:\n" + said;
        self.sent_system = True;
    }
    q = queue.Queue();
    self.events = q;
    self.approve = task.approve;
    n = self.send(
        "session/prompt", {"sessionId": self.session, "prompt": [{"type": "text", "text": said}]}
    );
    finished = queue.Queue();
    threading.Thread(
        target=lambda { finished.put(self.await_answer(n, float(self.timeout))); }, daemon=True
    ).start();
    whole = "";
    got: any = None;
    while got is None {
        try {
            event: ByEvent = q.get(timeout=0.2);
            if event.kind == ByEventKind.TEXT {
                whole += event.text;
            }
            yield event;
            continue;
        } except queue.Empty {}
        try {
            got = finished.get_nowait();
        } except queue.Empty {}
    }
    while not q.empty() {
        event: ByEvent = q.get();
        if event.kind == ByEventKind.TEXT {
            whole += event.text;
        }
        yield event;
    }
    self.events = None;
    self.approve = None;
    if "error" in got {
        raise ByError(task.name + ": the agent failed: " + str(got["error"].get("message", got)));
    }
    why = str(got.get("result", {}).get("stopReason", "end_turn"));
    if why == "refusal" {
        raise ByError(task.name + ": the agent declined this task");
    }
    yield ByEvent(kind=ByEventKind.USAGE, usage=ByUsage(model=task.model));
    ended = ByEnd.ANSWERED;
    if why == "max_tokens" or why == "max_turn_requests" {
        ended = ByEnd.CUT;
    } elif why == "cancelled" {
        ended = ByEnd.STOPPED;
    }
    yield ByEvent(kind=ByEventKind.DONE, text=whole, ended=ended);
}

impl Acp.reads -> Reads {
    return Reads();
}
