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

impl output_of(update: dict[str, any]) -> str {
    raw = update.get("rawOutput");
    if isinstance(raw, str) and raw != "" {
        return raw;
    }
    said = text_of(update.get("content") or []);
    if said != "" {
        return said;
    }
    changed = [
        "changed " + str(c.get("path", "a file"))
        for c in update.get("content") or []
        if isinstance(c, dict) and c.get("type") == "diff"
    ];
    if len(changed) > 0 {
        return "\n".join(changed);
    }
    return json.dumps(raw) if raw is not None else str(update.get("status", ""));
}

impl option_of(options: list[any], category: str) -> dict[str, any] {
    for o in options {
        if isinstance(o, dict) and category in [o.get("category"), o.get("id")] {
            return o;
        }
    }
    return {};
}

impl choices_of(option: dict[str, any]) -> list[tuple[str, str]] {
    out: list[tuple[str, str]] = [];
    for c in option.get("options") or [] {
        if not isinstance(c, dict) {
            continue;
        }
        if isinstance(c.get("options"), list) {
            out.extend(choices_of(c));
        } elif "value" in c {
            out.append((str(c["value"]), str(c.get("name", c["value"]))));
        }
    }
    return out;
}

impl way_in(methods: list[any], key: bool) -> str {
    for m in methods {
        if not isinstance(m, dict) or m.get("type", "agent") != "agent" {
            continue;
        }
        mid = str(m.get("id", ""));
        words = (mid + " " + str(m.get("name", ""))).lower();
        by_key = "api-key" in json.dumps(m.get("_meta", {}))
            or "api-key" in mid
            or "api_key" in mid;
        skips = ["key", "vertex", "gateway", "token", "cached"];
        other = any([w in words for w in skips]);
        if by_key == key and (key or not other) and mid != "" {
            return mid;
        }
    }
    return "";
}

impl failure(who: str, reply: dict[str, any], ways: list[any]) -> ByError {
    err = reply.get("error");
    code = err.get("code") if isinstance(err, dict) else None;
    said = str(err.get("message", err)) if isinstance(err, dict) else str(err);
    low = said.lower();
    signs = ["auth", "log in", "login", "sign in", "api key", "credential"];
    if code == -32000 or any([w in low for w in signs]) {
        out = NotSignedIn(who + ": the agent is not signed in: " + said);
        out.way = way_in(ways, False);
        return out;
    }
    return ByError(who + ": the agent failed: " + said);
}

impl Door.say(code: int, body: str) {
    data = body.encode("utf-8");
    self.send_response(code);
    self.send_header("Content-Type", "application/json");
    self.send_header("Content-Length", str(len(data)));
    self.end_headers();
    self.wfile.write(data);
}

impl Door.log_message(format: str, *args: any) {}

impl Door.do_GET {
    self.say(405, "");
}

impl Door.do_POST {
    raw = self.rfile.read(int(self.headers.get("Content-Length") or "0"));
    key = str(self.headers.get("Authorization") or "").removeprefix("Bearer ");
    shelf = shelves.get(key);
    if shelf is None {
        self.say(401, "");
        return;
    }
    try {
        msg: any = json.loads(raw);
    } except ValueError {
        self.say(400, "");
        return;
    }
    if not isinstance(msg, dict) {
        self.say(400, "");
    } elif "id" not in msg {
        self.say(202, "");
    } elif msg.get("method") == "tools/call" {
        self.run_tool(shelf, msg);
    } else {
        self.say(
            200, json.dumps({"jsonrpc": "2.0", "id": msg["id"], **served(shelf, msg)})
        );
    }
}

impl Door.run_tool(shelf: Shelf, msg: dict[str, any]) {
    p = msg.get("params") or {};
    self.send_response(200);
    self.send_header("Content-Type", "text/event-stream");
    self.send_header("Cache-Control", "no-cache");
    self.end_headers();
    beat = lambda {
        self.wfile.write(b": working\n\n");
        self.wfile.flush();
    };
    try {
        beat();
        got = tool_reply(shelf, str(p.get("name", "")), p.get("arguments") or {}, beat);
        reply = json.dumps({"jsonrpc": "2.0", "id": msg["id"], **got});
        self.wfile.write(f"event: message\ndata: {reply}\n\n".encode("utf-8"));
        self.wfile.flush();
    } except OSError {}
}

impl door_port -> int {
    with door_lock {
        if len(door) == 0 {
            server = ThreadingHTTPServer(("127.0.0.1", 0), Door);
            server.daemon_threads = True;
            door.append(int(server.server_address[1]));
            threading.Thread(target=server.serve_forever, daemon=True).start();
        }
        return door[0];
    }
}

impl served(shelf: Shelf, msg: dict[str, any]) -> dict[str, any] {
    how = str(msg.get("method", ""));
    p = msg.get("params") or {};
    if how == "initialize" {
        return {
            "result": {
                "protocolVersion": p.get("protocolVersion", "2025-06-18"),
                "capabilities": {"tools": {}},
                "serverInfo": {"name": "program", "version": "1"},
            },
        };
    } elif how == "ping" {
        return {"result": {}};
    } elif how == "tools/list" {
        return {
            "result": {
                "tools": [
                    {
                        "name": t.name,
                        "description": t.doc,
                        "inputSchema": t.schema,
                        "_meta": {"anthropic/alwaysLoad": True},
                    }
                    for t in shelf.tools
                ],
            },
        };
    }
    return {"error": {"code": -32601, "message": "not offered: " + how}};
}

impl tool_reply(
    shelf: Shelf, name: str, args: any, beat: Callable[[], None]
) -> dict[str, any] {
    ask = Wanted(name=name, raw=json.dumps(args), done=threading.Event());
    q = shelf.events;
    if q is not None {
        q.put(ask);
        try {
            while not ask.done.wait(2.0) {
                if shelf.events is not q {
                    break;
                }
                beat();
            }
        } except OSError {
            ask.left = True;
            raise;
        }
    }
    if not ask.done.is_set() {
        ask.text = "the tool was not run: the program's task is over";
        ask.failed = True;
    }
    return {
        "result": {
            "content": blocks_of(
                [Part(kind=PartKind.TEXT, text=ask.text)] + ask.parts
            ),
            "isError": ask.failed,
        },
    };
}

impl blocks_of(parts: list[Part]) -> list[dict[str, any]] {
    out: list[dict[str, any]] = [];
    for p in parts {
        kind = p.ctype.split("/")[0];
        if p.kind != PartKind.MEDIA {
            out.append({"type": "text", "text": p.text});
        } elif kind in ["image", "audio"] {
            data = base64.b64encode(p.data).decode("ascii");
            out.append({"type": kind, "mimeType": p.ctype, "data": data});
        } else {
            held: dict[str, any] = {
                "uri": "program:///" + p.name,
                "mimeType": p.ctype,
            };
            if kind == "text" or p.ctype == "application/json" {
                held["text"] = p.data.decode("utf-8", "replace");
            } else {
                held["blob"] = base64.b64encode(p.data).decode("ascii");
            }
            out.append({"type": "resource", "resource": held});
        }
    }
    return out;
}

impl is_own(shelf: Shelf | None, u: dict[str, any], by_title: bool) -> bool {
    if shelf is None {
        return False;
    }
    names = [t.name for t in shelf.tools];
    given = u.get("rawInput");
    raw: dict[str, any] = given if isinstance(given, dict) else {};
    if "command" in raw {
        return False;
    }
    if raw.get("server") == "program" and raw.get("tool") in names {
        return True;
    }
    title = str(u.get("title", "")) if by_title else "";
    return str(u.get("name", "")) in ["mcp__program__" + n for n in names]
        or title in ["program_" + n for n in names];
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
    self.queues = False;
    self.http = False;
    self.shows = {};
    self.ways = [];
    self.by_key = "";
    self.sessions = {};
    self.owners = {};
    self.lost = {};
}

impl Acp.open(host: dyn Host) {}

impl Acp.does_tasks -> bool {
    return True;
}

impl Acp.ready {
    with self.cond {
        if self.proc is None or not self.alive {
            self.start();
        }
    }
}

impl Acp.start {
    cmd = self.command if len(self.command) > 0 else chosen_agent();
    where = self.dir if self.dir != "" else tempfile.mkdtemp(prefix="neojac-acp-");
    self.where = os.path.abspath(os.path.expanduser(where));
    given: dict[str, str] = dict(os.environ);
    given.update(self.env);
    found = shutil.which(cmd[0], path=given.get("PATH"));
    if found is not None {
        cmd = [found] + cmd[1:];
    }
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
            creationflags=0x08000000 if sys.platform.startswith("win") else 0,
        );
    } except (OSError, ValueError) as e {
        raise ByError("[llm acp] the agent did not start: " + str(e));
    }
    self.alive = True;
    self.tail = [];
    self.lost.update({o: s.id for (o, s) in self.sessions.items()});
    for old in self.sessions.values() {
        self.drop(old);
    }
    self.sessions = {};
    self.owners = {};
    threading.Thread(target=self.read, args=(self.proc,), daemon=True).start();
    threading.Thread(target=self.drain, args=(self.proc,), daemon=True).start();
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
    hello = got.get("result") or {};
    offered = hello.get("agentCapabilities") or {};
    extra = (offered.get("_meta") or {}).get("claudeCode") or {};
    self.loads = bool(offered.get("loadSession", False));
    self.queues = bool(offered.get("promptQueueing") or extra.get("promptQueueing"));
    self.http = bool((offered.get("mcpCapabilities") or {}).get("http", False));
    self.shows = offered.get("promptCapabilities") or {};
    self.ways = hello.get("authMethods") or [];
    if self.by_key != "" {
        self.call("authenticate", {"methodId": self.by_key}, 60.0);
    }
}

impl Acp.shelf_for(task: Task) -> Shelf | None {
    if len(task.tools) == 0 {
        return None;
    }
    if not self.http {
        raise ByError(task.name + ": this agent can't be given the program's tools");
    }
    shelf = Shelf(tools=task.tools, key=secrets.token_hex(24));
    shelves[shelf.key] = shelf;
    return shelf;
}

impl Acp.drop(s: Session) {
    if s.shelf is not None {
        shelves.pop(s.shelf.key, None);
    }
}

impl Acp.session_for(task: Task) -> Session {
    with self.cond {
        if task.owner in self.sessions {
            kept = self.sessions[task.owner];
            had = kept.shelf.tools if kept.shelf is not None else [];
            if [t.name for t in had] != [t.name for t in task.tools] {
                raise ByError(
                    task.name + ": the tools changed in a session; reset() starts anew"
                );
            }
            return kept;
        }
        before = self.lost.pop(task.owner, "") if self.loads else "";
    }
    if task.resume != "" and not self.loads {
        raise ByError(task.name + ": this agent can't resume a session");
    }
    sid = task.resume or before;
    shelf = self.shelf_for(task);
    servers: list[dict[str, any]] = [];
    if shelf is not None {
        servers.append({
            "type": "http",
            "name": "program",
            "url": f"http://127.0.0.1:{door_port()}/mcp",
            "headers": [{"name": "Authorization", "value": "Bearer " + shelf.key}],
        });
    }
    got: dict[str, any] = {};
    if sid != "" {
        got = self.call(
            "session/load",
            {"sessionId": sid, "cwd": self.where, "mcpServers": servers},
            120.0,
        );
        if "error" in got and task.resume != "" {
            raise ByError(
                task.name
                    + ": the agent could not resume session "
                    + sid
                    + ": "
                    + str(got["error"].get("message", got["error"])),
            );
        }
    }
    if sid == "" or "error" in got {
        got = self.call(
            "session/new", {"cwd": self.where, "mcpServers": servers}, 120.0
        );
        if "error" in got {
            raise failure(task.name, got, self.ways);
        }
        sid = str(got["result"]["sessionId"]);
    }
    result = got.get("result") or {};
    modes = result.get("modes") or {};
    ids = [m.get("id") for m in modes.get("availableModes", [])];
    if self.mode != "" and self.mode in ids {
        self.call("session/set_mode", {"sessionId": sid, "modeId": self.mode}, 30.0);
    }
    s = Session(
        id=sid,
        shelf=shelf,
        busy=threading.Lock(),
        options=result.get("configOptions") or [],
    );
    with self.cond {
        self.sessions[task.owner] = s;
        self.owners[sid] = task.owner;
    }
    return s;
}

impl Acp.tune(s: Session, task: Task) {
    wants = [("model", task.model), ("thought_level", str(task.effort.value))];
    for (category, want) in wants {
        option = option_of(s.options, category);
        if want == "" or option.get("currentValue") == want {
            continue;
        }
        if category != "model" and want not in [c[0] for c in choices_of(option)] {
            continue;
        }
        got = self.call(
            "session/set_config_option",
            {"sessionId": s.id, "configId": option.get("id", category), "value": want},
            30.0,
        );
        if "error" in got {
            raise ByError(
                task.name
                    + ": the agent did not take "
                    + category
                    + " "
                    + want
                    + ": "
                    + str(got["error"].get("message", got["error"])),
            );
        }
        s.options = (got.get("result") or {}).get("configOptions") or s.options;
    }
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

impl Acp.post(n: int, method: str, params: dict[str, any]) {
    if not self.write({"jsonrpc": "2.0", "id": n, "method": method, "params": params}) {
        with self.cond {
            self.answers[n] = {"error": {"code": -1, "message": self.why()}};
            self.cond.notify_all();
        }
    }
}

impl Acp.notify(method: str, params: dict[str, any]) -> bool {
    return self.write({"jsonrpc": "2.0", "method": method, "params": params});
}

impl Acp.send(method: str, params: dict[str, any]) -> int {
    with self.cond {
        self.next_id += 1;
        n = self.next_id;
    }
    self.post(n, method, params);
    return n;
}

impl Acp.await_answer(n: int, secs: float) -> dict[str, any] {
    end = time.time() + secs;
    with self.cond {
        proc = self.proc;
        while n not in self.answers {
            if not self.alive or self.proc is not proc {
                return {"error": {"code": -1, "message": self.why()}};
            }
            left = end - time.time() if secs > 0 else 1.0;
            if left <= 0 {
                return {"error": {"code": -2, "message": "no answer in time"}};
            }
            self.cond.wait(min(left, 1.0));
        }
        return self.answers.pop(n);
    }
}

impl Acp.answers_of(turn: Turn) -> list[dict[str, any]] {
    got: list[dict[str, any]] = [];
    while True {
        got.append(self.await_answer(turn.asked[len(got)], float(self.timeout)));
        with self.cond {
            if len(got) == len(turn.asked) {
                turn.open = False;
                return got;
            }
        }
    }
}

impl Acp.call(method: str, params: dict[str, any], secs: float) -> dict[str, any] {
    return self.await_answer(self.send(method, params), secs);
}

impl Acp.read(proc: any) {
    try {
        for line in proc.stdout {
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
    try {
        code = str(proc.wait(5));
    } except subprocess.TimeoutExpired {
        code = "none";
    }
    with self.cond {
        if self.proc is proc {
            self.tail = (self.tail + ["it quit (exit code " + code + ")"])[-8:];
            self.alive = False;
            self.cond.notify_all();
        }
    }
}

impl Acp.drain(proc: any) {
    try {
        for line in proc.stderr {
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
    if what == "config_option_update" {
        s.options = u.get("configOptions") or s.options;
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
    } elif what in ["tool_call", "tool_call_update"] {
        self.step(s, u);
    } elif what == "plan" {
        steps = [
            str(e.get("content", ""))
            for e in u.get("entries", [])
            if isinstance(e, dict)
        ];
        q.put(ByEvent(kind=ByEventKind.PLAN, text="\n".join(steps)));
    }
}

impl Acp.step(s: Session, u: dict[str, any]) {
    tid = str(u.get("toolCallId", ""));
    if tid not in s.tools {
        s.tools[tid] = Tool();
    }
    t = s.tools[tid];
    t.name = str(u.get("name") or t.name);
    if is_own(s.shelf, u, False) {
        t.ours = True;
    }
    if t.ours or is_own(s.shelf, u, True) {
        t.shown = True;
        t.done = True;
    }
    t.kind = str(u.get("kind") or t.kind);
    t.title = str(u.get("title") or t.title);
    given = u.get("rawInput");
    if isinstance(given, dict) and len(given) > 0 {
        t.args = given;
    }
    status = str(u.get("status", ""));
    done = status in ["completed", "failed"];
    if not t.shown
        and (len(t.args) > 0 and status != "pending" or done or status == "in_progress")
    {
        t.shown = True;
        s.events.put(
            ByEvent(
                kind=ByEventKind.TOOL_CALL,
                text=t.title,
                tool=t.name or t.title,
                tool_kind=t.kind,
                call_id=tid,
                args=t.args,
            ),
        );
    }
    if done and not t.done {
        t.done = True;
        s.events.put(
            ByEvent(
                kind=ByEventKind.TOOL_RESULT,
                tool=t.name or t.title,
                tool_kind=t.kind,
                call_id=tid,
                result=output_of(u),
                failed=status == "failed",
            ),
        );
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
    tid = str(t.get("toolCallId", ""));
    known = s.tools.get(tid, Tool()) if s is not None else Tool();
    given = t.get("rawInput");
    asked = Approval(
        tool=str(t.get("title") or known.title),
        kind=str(t.get("kind") or known.kind),
        args=given if isinstance(given, dict) and len(given) > 0 else known.args,
        call_id=tid,
    );
    allow = known.ours or (s is not None and is_own(s.shelf, t, False));
    rule = s.approve if s is not None else None;
    if rule is not None and not allow {
        try {
            allow = bool(rule(asked));
        } except Exception as e {
            self.tail = (self.tail + ["allow failed: " + str(e)])[-8:];
        }
    }
    turn = s.turn if s is not None else None;
    picked = pick_option(p.get("options", []), allow);
    if turn is not None and turn.stopping {
        picked = "";
    }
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
    self.ready();
    s = self.session_for(task);
    with s.busy {
        self.tune(s, task);
        said = task.prompt;
        if s.told != task.system {
            said = task.system + "\n\nThe arguments, as JSON:\n" + said;
            s.told = task.system;
        }
        q = queue.Queue();
        s.events = q;
        if s.shelf is not None {
            s.shelf.events = q;
        }
        s.approve = task.approve;
        cost_before = s.cost;
        s.tools = {};
        turn = Turn(
            asked=[
                self.send(
                    "session/prompt",
                    {
                        "sessionId": s.id,
                        "prompt": blocks_of(
                            [Part(kind=PartKind.TEXT, text=said)] + task.files
                        ),
                    },
                ),
            ],
        );
        s.turn = turn;
        finished = queue.Queue();
        threading.Thread(
            target=lambda {
                finished.put(self.answers_of(turn));
                q.put(None);
            },
            daemon=True,
        ).start();
        whole = "";
        replies: any = None;
        try {
            while True {
                got = q.get();
                if got is None {
                    break;
                }
                if isinstance(got, Wanted) {
                    wanted: Wanted = got;
                    if wanted.left {
                        continue;
                    }
                    cid = "program-" + secrets.token_hex(4);
                    yield ByEvent(
                        kind=ByEventKind.TOOL_CALL,
                        text=wanted.name,
                        tool=wanted.name,
                        call_id=cid,
                        args=json.loads(wanted.raw),
                    );
                    (wanted.text, wanted.failed, wanted.parts) = task.run(
                        wanted.name, wanted.raw
                    );
                    wanted.done.set();
                    yield ByEvent(
                        kind=ByEventKind.TOOL_RESULT,
                        tool=wanted.name,
                        call_id=cid,
                        result=wanted.text,
                        failed=wanted.failed,
                    );
                    continue;
                }
                event: ByEvent = got;
                if event.kind == ByEventKind.TEXT {
                    whole += event.text;
                }
                yield event;
            }
            replies = finished.get();
        } finally {
            s.events = None;
            s.approve = None;
            if s.shelf is not None {
                s.shelf.events = None;
            }
            late = replies is not None
                and (replies[-1].get("error") or {}).get("code") == -2;
            if replies is None or late {
                self.notify("session/cancel", {"sessionId": s.id});
            }
        }
        if "error" in replies[-1] {
            raise failure(task.name, replies[-1], self.ways);
        }
        result = replies[-1].get("result") or {};
        why = str(result.get("stopReason", "end_turn"));
        spent = [tokens_of(r.get("result") or {}) for r in replies];
        (read_in, wrote, cache_read, cache_write) = [
            sum([each[i] for each in spent])
            for i in range(4)
        ];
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
        if why == "refusal" {
            raise ByError(task.name + ": the agent declined this task");
        }
        ended = ByEnd.ANSWERED;
        if why == "max_tokens" or why == "max_turn_requests" {
            ended = ByEnd.CUT;
        } elif why == "cancelled" {
            ended = ByEnd.STOPPED;
        }
        yield ByEvent(kind=ByEventKind.DONE, text=whole, ended=ended);
    }
}

impl Acp.connect(task: Task) {
    self.ready();
    self.tune(self.session_for(task), task);
}

impl Acp.tell(owner: str, text: str) -> bool {
    with self.cond {
        s = self.sessions.get(owner);
        turn = s.turn if s is not None else None;
        if turn is None or not turn.open or turn.stopping or not self.queues {
            return False;
        }
        self.next_id += 1;
        n = self.next_id;
        turn.asked.append(n);
    }
    said = [{"type": "text", "text": text}];
    self.post(n, "session/prompt", {"sessionId": s.id, "prompt": said});
    return True;
}

impl Acp.stop(owner: str) {
    with self.cond {
        s = self.sessions.get(owner);
        turn = s.turn if s is not None else None;
        if turn is None or not turn.open {
            return;
        }
        turn.stopping = True;
    }
    self.notify("session/cancel", {"sessionId": s.id});
}

impl Acp.close {
    with self.cond {
        proc = self.proc;
        self.lost.update({o: s.id for (o, s) in self.sessions.items()});
        for old in self.sessions.values() {
            self.drop(old);
        }
        self.sessions = {};
        self.owners = {};
        self.proc = None;
        self.alive = False;
        self.cond.notify_all();
    }
    if proc is not None {
        threading.Thread(target=self.end, args=(proc,), daemon=True).start();
    }
}

impl Acp.end(proc: any) {
    try {
        proc.stdin.close();
    } except (OSError, ValueError) {}
    for ending in [None, proc.terminate, proc.kill] {
        if ending is not None {
            ending();
        }
        try {
            proc.wait(3);
            return;
        } except subprocess.TimeoutExpired {}
    }
}

impl Acp.models(owner: str) -> list[tuple[str, str]] {
    with self.cond {
        s = self.sessions.get(owner);
    }
    return choices_of(option_of(s.options, "model")) if s is not None else [];
}

impl Acp.sign_in(key: bool) -> bool {
    self.ready();
    way = way_in(self.ways, key);
    if way == "" {
        return False;
    }
    got = self.call("authenticate", {"methodId": way}, 60.0 if key else 600.0);
    if "error" in got {
        raise failure("sign_in", got, self.ways);
    }
    if key {
        self.by_key = way;
    }
    return True;
}

impl Acp.forget(owner: str) {
    with self.cond {
        self.lost.pop(owner, None);
        s = self.sessions.pop(owner, None);
        if s is not None {
            self.owners.pop(s.id, None);
            self.drop(s);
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
    self.ready();
    kinds: dict[str, int] = {};
    if self.shows.get("image", False) {
        for t in ["png", "jpeg", "gif", "webp"] {
            kinds["image/" + t] = 5242880;
        }
    }
    if self.shows.get("audio", False) {
        kinds["audio/*"] = 10485760;
    }
    if self.shows.get("embeddedContext", False) {
        kinds["application/pdf"] = 20971520;
        kinds["application/json"] = 1048576;
        kinds["text/*"] = 1048576;
    }
    return Reads(kinds=kinds, most=33554432);
}
