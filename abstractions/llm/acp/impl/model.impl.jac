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
        "[llm acp] no agent: give `command` in its table, or add one with "
        "`neojac agent add`"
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
    wanted = ["allow_once", "allow_always"]
        if allow
        else ["reject_once", "reject_always"];
    for kind in wanted {
        for o in options {
            if isinstance(o, dict) and o.get("kind") == kind {
                return str(o.get("optionId", ""));
            }
        }
    }
    return "";
}

impl tokens_of(result: dict[str, any]) -> list[int] {
    each = ((result.get("_meta") or {}).get("quota") or {}).get("model_usage");
    if isinstance(each, list) and len(each) > 0 {
        total = [0, 0, 0, 0];
        for m in each {
            c = (m.get("token_count") or {}) if isinstance(m, dict) else {};
            total[0] += int(c.get("inputTokens", 0) or 0);
            total[1] += int(c.get("outputTokens", 0) or 0);
            total[2] += int(c.get("cachedInputTokens", 0) or 0);
            total[3] += int(c.get("cachedWriteTokens", 0) or 0);
        }
        return total;
    }
    u = result.get("usage") or {};
    return [
        int(u.get("inputTokens", 0) or 0),
        int(u.get("outputTokens", 0) or 0),
        int(u.get("cachedReadTokens", 0) or 0),
        int(u.get("cachedWriteTokens", 0) or 0),
    ];
}

impl Acp.postinit {
    self.proc = None;
    self.lock = threading.Lock();
    self.cond = threading.Condition();
    self.next_id = 0;
    self.answers = {};
    self.alive = False;
    self.tail = [];
    self.where = "";
    self.loads = False;
    self.sessions = {};
    self.owners = {};
    self.lost = {};
}

impl Acp.open(host: dyn Host) {}

impl Acp.does_tasks -> bool {
    return True;
}

impl Acp.start {
    cmd = self.command if len(self.command) > 0 else chosen_agent();
    where = self.dir if self.dir != "" else tempfile.mkdtemp(prefix="neojac-acp-");
    self.where = os.path.abspath(os.path.expanduser(where));
    given: dict[str, str] = dict(os.environ);
    given.update(self.env);
    try {
        self.proc = subprocess.Popen(
            cmd,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            cwd=self.where,
            env=given,
            text=True,
            encoding="utf-8",
            errors="replace",
            bufsize=1,
        );
    } except (OSError, ValueError) as e {
        raise ByError("[llm acp] the agent did not start: " + str(e));
    }
    self.alive = True;
    self.lost = {o: s.id for (o, s) in self.sessions.items()};
    self.sessions = {};
    self.owners = {};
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
    offered = got.get("result", {}).get("agentCapabilities") or {};
    self.loads = bool(offered.get("loadSession", False));
}

impl Acp.session_for(task: Task) -> Session {
    with self.cond {
        if task.owner in self.sessions {
            return self.sessions[task.owner];
        }
        resume = task.resume or self.lost.pop(task.owner, "");
    }
    if resume != "" {
        if not self.loads {
            raise ByError(task.name + ": this agent can't resume a session");
        }
        got = self.call(
            "session/load",
            {"sessionId": resume, "cwd": self.where, "mcpServers": []},
            120.0,
        );
        if "error" in got {
            raise ByError(
                task.name
                    + ": the agent could not resume session "
                    + resume
                    + ": "
                    + str(got["error"].get("message", got["error"])),
            );
        }
        sid = resume;
        result = got.get("result") or {};
    } else {
        got = self.call("session/new", {"cwd": self.where, "mcpServers": []}, 60.0);
        if "error" in got {
            raise ByError(
                "[llm acp] the agent opened no session: " + str(got["error"])
            );
        }
        result = got["result"];
        sid = str(result["sessionId"]);
    }
    modes = result.get("modes") or {};
    ids = [m.get("id") for m in modes.get("availableModes", [])];
    if self.mode != "" and self.mode in ids {
        self.call("session/set_mode", {"sessionId": sid, "modeId": self.mode}, 30.0);
    }
    s = Session(id=sid, busy=threading.Lock());
    with self.cond {
        self.sessions[task.owner] = s;
        self.owners[sid] = task.owner;
    }
    return s;
}

impl Acp.write(msg: dict[str, any]) -> bool {
    line = json.dumps(msg, ensure_ascii=False) + "\n";
    with self.lock {
        try {
            self.proc.stdin.write(line);
            self.proc.stdin.flush();
            return True;
        } except (OSError, ValueError, AttributeError) {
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
    with self.cond {
        owner = self.owners.get(str(params.get("sessionId", "")), "");
        s = self.sessions.get(owner);
    }
    if s is None {
        return;
    }
    u = params.get("update") or {};
    what = u.get("sessionUpdate", "");
    if what == "usage_update" {
        spent = u.get("cost");
        if isinstance(spent, dict) and spent.get("amount") is not None {
            s.cost = float(spent["amount"]);
        }
        named = (u.get("_meta") or {}).get("_claude/model");
        if named {
            s.model = str(named);
        }
        return;
    }
    q = s.events;
    if q is None {
        return;
    }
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
        steps = [
            str(e.get("content", ""))
            for e in u.get("entries", [])
            if isinstance(e, dict)
        ];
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
    with self.cond {
        s = self.sessions.get(self.owners.get(str(p.get("sessionId", "")), ""));
    }
    t = p.get("toolCall") or {};
    given = t.get("rawInput");
    asked = Approval(
        tool=str(t.get("title", "")),
        kind=str(t.get("kind", "")),
        args=given if isinstance(given, dict) else {},
        call_id=str(t.get("toolCallId", "")),
    );
    allow = False;
    rule = s.approve if s is not None else None;
    if rule is not None {
        try {
            allow = bool(rule(asked));
        } except Exception as e {
            self.tail = (self.tail + ["allow failed: " + str(e)])[-8:];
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
    raise ByError(
        "[llm acp] an agent does whole tasks: it is asked through work(), not ask()"
    );
}

impl Acp.work(task: Task) -> Iterator[ByEvent] {
    with self.cond {
        if self.proc is None or not self.alive {
            self.start();
        }
    }
    s = self.session_for(task);
    with s.busy {
        said = task.prompt;
        if s.told != task.system {
            said = task.system + "\n\nThe arguments, as JSON:\n" + said;
            s.told = task.system;
        }
        q = queue.Queue();
        s.events = q;
        s.approve = task.approve;
        cost_before = s.cost;
        n = self.send(
            "session/prompt",
            {"sessionId": s.id, "prompt": [{"type": "text", "text": said}]},
        );
        finished = queue.Queue();
        threading.Thread(
            target=lambda {
                finished.put(self.await_answer(n, float(self.timeout)));
            },
            daemon=True,
        ).start();
        whole = "";
        got: any = None;
        try {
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
        } finally {
            s.events = None;
            s.approve = None;
            if got is None {
                self.write({
                    "jsonrpc": "2.0",
                    "method": "session/cancel",
                    "params": {"sessionId": s.id},
                });
            }
        }
        if "error" in got {
            raise ByError(
                task.name
                    + ": the agent failed: "
                    + str(got["error"].get("message", got))
            );
        }
        result = got.get("result") or {};
        why = str(result.get("stopReason", "end_turn"));
        if why == "refusal" {
            raise ByError(task.name + ": the agent declined this task");
        }
        (read_in, wrote, cache_read, cache_write) = tokens_of(result);
        yield ByEvent(
            kind=ByEventKind.USAGE,
            usage=ByUsage(
                input_tokens=read_in,
                output_tokens=wrote,
                cache_read_tokens=cache_read,
                cache_write_tokens=cache_write,
                model=s.model if s.model != "" else task.model,
                cost=round(s.cost - cost_before, 6) if s.cost > cost_before else None,
            ),
        );
        ended = ByEnd.ANSWERED;
        if why == "max_tokens" or why == "max_turn_requests" {
            ended = ByEnd.CUT;
        } elif why == "cancelled" {
            ended = ByEnd.STOPPED;
        }
        yield ByEvent(kind=ByEventKind.DONE, text=whole, ended=ended);
    }
}

impl Acp.stop(owner: str) {
    with self.cond {
        s = self.sessions.get(owner);
    }
    if s is not None {
        self.write({
            "jsonrpc": "2.0",
            "method": "session/cancel",
            "params": {"sessionId": s.id},
        });
    }
}

impl Acp.forget(owner: str) {
    with self.cond {
        s = self.sessions.pop(owner, None);
        if s is not None {
            self.owners.pop(s.id, None);
        }
    }
}

impl Acp.session_of(owner: str) -> str {
    with self.cond {
        s = self.sessions.get(owner);
    }
    return s.id if s is not None else "";
}

impl Acp.reads -> Reads {
    return Reads();
}
