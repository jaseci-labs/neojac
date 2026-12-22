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
        "[llm acp] no agent: give `command` in its table, or add one with `neojac "
        "agent add`",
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
    try {
        listed = tool_lists[key];
    } except KeyError {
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
        self.run_tool(key, msg);
    } else {
        self.say(
            200, json.dumps({"jsonrpc": "2.0", "id": msg["id"], **served(listed, msg)})
        );
    }
}

impl Door.run_tool(key: str, msg: dict[str, any]) {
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
        got = tool_reply(key, str(p.get("name", "")), p.get("arguments") or {}, beat);
        reply = json.dumps({"jsonrpc": "2.0", "id": msg["id"], **json.loads(got)});
        self.wfile.write(f"event: message\ndata: {reply}\n\n".encode("utf-8"));
        self.wfile.flush();
    } except OSError {}
}

impl door_port -> int {
    with door_lock {
        if len(door) == 0 {
            up = SimpleQueue[int]();
            threading.Thread(target=serve_door, args=(up,), daemon=True).start();
            door.append(up.get());
        }
        return door[0];
    }
}

impl serve_door(up: SimpleQueue[int]) {
    server = ThreadingHTTPServer(("127.0.0.1", 0), Door);
    server.daemon_threads = True;
    up.put(int(server.server_address[1]));
    server.serve_forever();
}

impl served(listed: str, msg: dict[str, any]) -> dict[str, any] {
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
        return {"result": {"tools": json.loads(listed)}};
    }
    return {"error": {"code": -32601, "message": "not offered: " + how}};
}

impl tool_reply(key: str, name: str, args: any, beat: Callable[[], None]) -> str {
    late = tool_result("the tool was not run: the program's task is over", True);
    room = queue_at(tool_rooms, key);
    if room is None {
        return late;
    }
    ticket = secrets.token_hex(8);
    back = SimpleQueue[str]();
    tool_waits[ticket] = back;
    asks = {"name": name, "args": args, "ticket": ticket};
    room.put(json.dumps({"method": "program/tool", "params": asks}));
    try {
        while True {
            try {
                return back.get(timeout=2.0);
            } except Empty {
                if queue_at(tool_rooms, key) is None {
                    return late;
                }
            }
            beat();
        }
    } finally {
        queue_at(tool_waits, ticket, True);
    }
}

impl tool_result(text: str, failed: bool, parts: list[Part] = []) -> str {
    shown = blocks_of([Part(kind=PartKind.TEXT, text=text)] + parts);
    return json.dumps({"result": {"content": shown, "isError": failed}});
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
            held: dict[str, any] = {"uri": "program:///" + p.name, "mimeType": p.ctype};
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

impl is_own(names: list[str], u: dict[str, any], by_title: bool) -> bool {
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

impl queue_at(
    of: ConcurrentDict[str, SimpleQueue[str]], key: str, take: bool = False
) -> SimpleQueue[str] | None {
    try {
        return of.pop(key) if take else of[key];
    } except KeyError {
        return None;
    }
}

impl note(tail: ConcurrentList[str], said: str) {
    tail.append(said[0:300]);
    if len(tail) > 8 {
        try {
            tail.pop(0);
        } except IndexError {}
    }
}

impl as_line(msg: dict[str, any]) -> str {
    return json.dumps({"jsonrpc": "2.0", **msg}, ensure_ascii=False) + "\n";
}

impl permitted(options: any, allow: bool, stopping: bool) -> dict[str, any] {
    picked = "" if stopping else pick_option(options or [], allow);
    if picked == "" {
        return {"outcome": {"outcome": "cancelled"}};
    }
    return {"outcome": {"outcome": "selected", "optionId": picked}};
}

impl keep_agent(
    how: str,
    up: SimpleQueue[str],
    routes: ConcurrentDict[str, SimpleQueue[str]],
    wire: SimpleQueue[tuple[str, str, str]],
    tail: ConcurrentList[str],
    ending: threading.Event,
    gone: threading.Event,
) {
    given = json.loads(how);
    try {
        proc = subprocess.Popen(
            given["cmd"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            cwd=given["where"],
            env=given["env"],
            creationflags=0x08000000 if sys.platform.startswith("win") else 0,
        );
    } except (OSError, ValueError) as e {
        up.put(str(e));
        return;
    }
    fds: list[int] = [];
    for pipe in [proc.stdin, proc.stdout, proc.stderr] {
        fds.append(os.dup(pipe.fileno()));
        pipe.close();
    }
    threading.Thread(
        target=write_agent, args=(fds[0], routes, wire, ending), daemon=True
    ).start();
    threading.Thread(
        target=read_agent, args=(fds[1], routes, wire, tail, ending), daemon=True
    ).start();
    threading.Thread(target=read_errors, args=(fds[2], tail), daemon=True).start();
    up.put("#" + str(proc.pid));
    ending.wait();
    wire.put(("end", "", ""));
    for push in [None, proc.terminate, proc.kill] {
        if push is not None {
            push();
        }
        try {
            note(tail, "it quit (exit code " + str(proc.wait(3)) + ")");
            break;
        } except subprocess.TimeoutExpired {}
    }
    gone.set();
    for q in routes.snapshot().values() {
        q.put("");
    }
}

impl read_agent(
    fd: int,
    routes: ConcurrentDict[str, SimpleQueue[str]],
    wire: SimpleQueue[tuple[str, str, str]],
    tail: ConcurrentList[str],
    ending: threading.Event,
) {
    try {
        with os.fdopen(fd, "r", encoding="utf-8", errors="replace") as said {
            for text in said {
                raw = text.strip();
                if raw == "" {
                    continue;
                }
                try {
                    msg: any = json.loads(raw);
                } except ValueError {
                    note(tail, raw);
                    continue;
                }
                if not isinstance(msg, dict) {
                    continue;
                }
                how = str(msg.get("method", ""));
                if how == "" {
                    q = queue_at(routes, "#" + str(msg.get("id")), True);
                    if q is not None {
                        q.put(raw);
                    }
                    continue;
                }
                p = msg.get("params");
                given: dict[str, any] = p if isinstance(p, dict) else {};
                room = queue_at(routes, str(given.get("sessionId", "")));
                asks = how == "session/request_permission";
                if room is not None and (asks or how == "session/update") {
                    room.put(raw);
                } elif "id" in msg {
                    reply: dict[str, any] = {"id": msg["id"]};
                    if asks {
                        reply["result"] = permitted(given.get("options"), False, False);
                    } else {
                        reply["error"] = {
                            "code": -32601,
                            "message": "not offered: " + how,
                        };
                    }
                    wire.put(("line", "", as_line(reply)));
                }
            }
        }
    } except (OSError, ValueError) {}
    ending.set();
}

impl read_errors(fd: int, tail: ConcurrentList[str]) {
    try {
        with os.fdopen(fd, "r", encoding="utf-8", errors="replace") as said {
            for text in said {
                if text.strip() != "" {
                    note(tail, text.strip());
                }
            }
        }
    } except (OSError, ValueError) {}
}

impl write_agent(
    fd: int,
    routes: ConcurrentDict[str, SimpleQueue[str]],
    wire: SimpleQueue[tuple[str, str, str]],
    ending: threading.Event,
) {
    n = 1;
    try {
        with os.fdopen(
            fd, "w", encoding="utf-8", errors="replace", newline="\n"
        ) as to {
            while True {
                (how, at, said) = wire.get();
                if how == "end" {
                    return;
                }
                if how == "stop" {
                    said = as_line({
                        "method": "session/cancel",
                        "params": {"sessionId": at},
                    });
                } elif how == "tell" {
                    room = queue_at(routes, at);
                    if room is None {
                        continue;
                    }
                    room.put(
                        json.dumps({"method": "program/asked", "params": {"n": n}})
                    );
                    routes["#" + str(n)] = room;
                    blocks = [{"type": "text", "text": said}];
                    said = as_line({
                        "id": n,
                        "method": "session/prompt",
                        "params": {"sessionId": at, "prompt": blocks},
                    });
                    n += 2;
                }
                to.write(said);
                to.flush();
            }
        }
    } except (OSError, ValueError) {
        ending.set();
    }
}

impl why(line: Line) -> str {
    said = line.tail.snapshot();
    for text in reversed(said) {
        low = text.lower();
        if "error" in low or "fail" in low or "not " in low {
            return text;
        }
    }
    return said[-1] if len(said) > 0 else "it stopped answering";
}

impl Acp.postinit {
    self.line = None;
    self.lock = threading.RLock();
    self.next_id = 0;
    self.where = "";
    self.loads = False;
    self.queues = False;
    self.http = False;
    self.shows = {};
    self.ways = [];
    self.by_key = "";
    self.sessions = {};
    self.lost = {};
    self.gates = {};
}

impl Acp.open(host: dyn Host) {}

impl Acp.does_tasks -> bool {
    return True;
}

impl Acp.ready -> Line {
    with self.lock {
        line = self.line;
        if line is None or line.ending.is_set() {
            return self.start();
        }
        return line;
    }
}

impl Acp.start -> Line {
    cmd = self.command if len(self.command) > 0 else chosen_agent();
    where = self.dir if self.dir != "" else tempfile.mkdtemp(prefix="neojac-acp-");
    self.where = os.path.abspath(os.path.expanduser(where));
    given: dict[str, str] = dict(os.environ);
    given.update(self.env);
    found = shutil.which(cmd[0], path=given.get("PATH"));
    if found is not None {
        cmd = [found] + cmd[1:];
    }
    line = Line(
        routes=ConcurrentDict[str, SimpleQueue[str]](),
        wire=SimpleQueue[tuple[str, str, str]](),
        tail=ConcurrentList[str](),
        ending=threading.Event(),
        gone=threading.Event(),
    );
    how = json.dumps({"cmd": cmd, "where": self.where, "env": given});
    up = SimpleQueue[str]();
    threading.Thread(
        target=keep_agent,
        args=(how, up, line.routes, line.wire, line.tail, line.ending, line.gone),
        daemon=True,
    ).start();
    said = up.get();
    if not said.startswith("#") {
        raise ByError("[llm acp] the agent did not start: " + said);
    }
    line.pid = int(said[1:]);
    self.leave();
    self.line = line;
    got = self.call(
        line,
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
        self.close();
        raise ByError("[llm acp] the agent did not start: " + why(line));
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
        self.call(line, "authenticate", {"methodId": self.by_key}, 60.0);
    }
    return line;
}

impl Acp.leave {
    for (owner, s) in self.sessions.items() {
        self.lost[owner] = s.id;
        if s.shelf != "" {
            tool_lists.pop(s.shelf);
        }
    }
    self.sessions = {};
}

impl Acp.shelve(task: Task) -> str {
    if len(task.tools) == 0 {
        return "";
    }
    if not self.http {
        raise ByError(task.name + ": this agent can't be given the program's tools");
    }
    key = secrets.token_hex(24);
    tool_lists[key] = json.dumps([
        {
            "name": t.name,
            "description": t.doc,
            "inputSchema": t.schema,
            "_meta": {"anthropic/alwaysLoad": True},
        }
        for t in task.tools
    ]);
    return key;
}

impl Acp.session_for(task: Task) -> Session {
    with self.lock {
        gate = self.gates.setdefault(task.owner, threading.Lock());
    }
    with gate {
        return self.open_session(task);
    }
}

impl Acp.open_session(task: Task) -> Session {
    line = self.ready();
    names = [t.name for t in task.tools];
    with self.lock {
        if task.owner in self.sessions {
            kept = self.sessions[task.owner];
            if kept.offers != names {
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
    shelf = self.shelve(task);
    servers: list[dict[str, any]] = [];
    if shelf != "" {
        servers.append({
            "type": "http",
            "name": "program",
            "url": f"http://127.0.0.1:{door_port()}/mcp",
            "headers": [{"name": "Authorization", "value": "Bearer " + shelf}],
        });
    }
    got: dict[str, any] = {};
    if sid != "" {
        got = self.call(
            line,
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
            line, "session/new", {"cwd": self.where, "mcpServers": servers}, 120.0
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
        self.call(
            line, "session/set_mode", {"sessionId": sid, "modeId": self.mode}, 30.0
        );
    }
    s = Session(
        id=sid,
        line=line,
        inbox=SimpleQueue[str](),
        busy=threading.Lock(),
        offers=names,
        shelf=shelf,
        options=result.get("configOptions") or [],
    );
    line.routes[sid] = s.inbox;
    with self.lock {
        self.sessions[task.owner] = s;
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
            s.line,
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

impl Acp.send(
    line: Line, method: str, params: dict[str, any], to: SimpleQueue[str]
) -> int {
    with self.lock {
        self.next_id += 2;
        n = self.next_id;
    }
    line.routes["#" + str(n)] = to;
    line.wire.put(("line", "", as_line({"id": n, "method": method, "params": params})));
    if line.gone.is_set() {
        to.put("");
    }
    return n;
}

impl Acp.call(
    line: Line, method: str, params: dict[str, any], secs: float
) -> dict[str, any] {
    back = SimpleQueue[str]();
    n = self.send(line, method, params, back);
    try {
        raw = back.get(timeout=secs);
    } except Empty {
        queue_at(line.routes, "#" + str(n), True);
        return {"error": {"code": -2, "message": "no answer in time"}};
    }
    if raw == "" {
        return {"error": {"code": -1, "message": why(line)}};
    }
    return json.loads(raw);
}

impl Acp.heard(s: Session, u: dict[str, any]) -> list[ByEvent] {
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
    } elif what == "config_option_update" {
        s.options = u.get("configOptions") or s.options;
    } elif what == "agent_message_chunk" {
        return [ByEvent(kind=ByEventKind.TEXT, text=text_of(u.get("content")))];
    } elif what == "agent_thought_chunk" {
        return [ByEvent(kind=ByEventKind.THINKING, text=text_of(u.get("content")))];
    } elif what in ["tool_call", "tool_call_update"] {
        return self.step(s, u);
    } elif what == "plan" {
        steps = [
            str(e.get("content", ""))
            for e in u.get("entries", [])
            if isinstance(e, dict)
        ];
        return [ByEvent(kind=ByEventKind.PLAN, text="\n".join(steps))];
    }
    return [];
}

impl Acp.step(s: Session, u: dict[str, any]) -> list[ByEvent] {
    out: list[ByEvent] = [];
    tid = str(u.get("toolCallId", ""));
    if tid not in s.tools {
        s.tools[tid] = Tool();
    }
    t = s.tools[tid];
    t.name = str(u.get("name") or t.name);
    if is_own(s.offers, u, False) {
        t.ours = True;
    }
    if t.ours or is_own(s.offers, u, True) {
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
        out.append(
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
        out.append(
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
    return out;
}

impl Acp.answer(s: Session, msg: dict[str, any], approve: any, stopping: bool) {
    p = msg.get("params") or {};
    t = p.get("toolCall") or {};
    tid = str(t.get("toolCallId", ""));
    known = s.tools.get(tid, Tool());
    given = t.get("rawInput");
    allow = known.ours or is_own(s.offers, t, False);
    if approve is not None and not allow and not stopping {
        asked = Approval(
            tool=str(t.get("title") or known.title),
            kind=str(t.get("kind") or known.kind),
            args=given if isinstance(given, dict) and len(given) > 0 else known.args,
            call_id=tid,
        );
        try {
            allow = bool(approve(asked));
        } except Exception as e {
            note(s.line.tail, "allow failed: " + str(e));
        }
    }
    said = permitted(p.get("options"), allow, stopping);
    s.line.wire.put(("line", "", as_line({"id": msg["id"], "result": said})));
}

impl Acp.next_line(s: Session, end: float) -> str | None {
    if self.timeout <= 0 {
        return s.inbox.get();
    }
    left = end - time.time();
    try {
        return s.inbox.get(timeout=left) if left > 0 else s.inbox.get_nowait();
    } except Empty {
        return None;
    }
}

impl Acp.quiet(s: Session) {
    while True {
        try {
            raw = s.inbox.get_nowait();
        } except Empty {
            return;
        }
        if raw == "" {
            continue;
        }
        msg = json.loads(raw);
        how = msg.get("method", "");
        p = msg.get("params") or {};
        if how == "session/update" {
            self.heard(s, p.get("update") or {});
        } elif how == "session/request_permission" {
            self.answer(s, msg, None, True);
        } elif how == "program/tool" {
            back = queue_at(tool_waits, p["ticket"]);
            if back is not None {
                back.put(
                    tool_result(
                        "the tool was not run: the program's task is over", True
                    ),
                );
            }
        }
    }
}

impl Acp.ask(request: ModelRequest) -> Iterator[ByEvent] {
    raise ByError(
        "[llm acp] an agent does whole tasks: it is asked through work(), not ask()"
    );
}

impl Acp.work(task: Task) -> Iterator[ByEvent] {
    s = self.session_for(task);
    with s.busy {
        self.quiet(s);
        self.tune(s, task);
        if is_stopping(task.call) {
            yield ByEvent(kind=ByEventKind.DONE, ended=ByEnd.STOPPED);
            return;
        }
        said = task.prompt;
        if s.told != task.system {
            said = task.system + "\n\nThe arguments, as JSON:\n" + said;
            s.told = task.system;
        }
        cost_before = s.cost;
        s.tools = {};
        if s.shelf != "" {
            tool_rooms[s.shelf] = s.inbox;
        }
        running = task.call if task.call != "" else begun(task.owner);
        call = running_at(running);
        asked = [
            self.send(
                s.line,
                "session/prompt",
                {
                    "sessionId": s.id,
                    "prompt": blocks_of(
                        [Part(kind=PartKind.TEXT, text=said)] + task.files
                    ),
                },
                s.inbox,
            ),
        ];
        with call as r {
            r.wire = s.line.wire;
            r.at = s.id;
            r.hears = self.queues;
            r.told = 0;
            early = r.stopping;
        }
        if early {
            s.line.wire.put(("stop", s.id, ""));
        }
        whole = "";
        told = 0;
        replies: dict[int, dict[str, any]] = {};
        done = False;
        lost: dict[str, any] | None = None;
        end = time.time() + self.timeout;
        try {
            while not done {
                raw = self.next_line(s, end);
                if raw is None {
                    lost = {"error": {"code": -2, "message": "no answer in time"}};
                    break;
                }
                if raw == "" {
                    lost = {"error": {"code": -1, "message": why(s.line)}};
                    break;
                }
                msg = json.loads(raw);
                how = msg.get("method", "");
                p = msg.get("params") or {};
                if how == "session/update" {
                    for event in self.heard(s, p.get("update") or {}) {
                        if event.kind == ByEventKind.TEXT {
                            whole += event.text;
                        }
                        yield event;
                    }
                } elif how == "session/request_permission" {
                    self.answer(s, msg, task.approve, is_stopping(running));
                } elif how == "program/asked" {
                    asked.append(int(p["n"]));
                    told += 1;
                } elif how == "program/tool" {
                    if queue_at(tool_waits, p["ticket"]) is None {
                        continue;
                    }
                    name = str(p["name"]);
                    cid = "program-" + secrets.token_hex(4);
                    yield ByEvent(
                        kind=ByEventKind.TOOL_CALL,
                        text=name,
                        tool=name,
                        call_id=cid,
                        args=p["args"],
                    );
                    (text, failed, parts) = task.run(name, json.dumps(p["args"]));
                    back = queue_at(tool_waits, p["ticket"]);
                    if back is not None {
                        back.put(tool_result(text, failed, parts));
                    }
                    yield ByEvent(
                        kind=ByEventKind.TOOL_RESULT,
                        tool=name,
                        call_id=cid,
                        result=text,
                        failed=failed,
                    );
                } elif msg.get("id") in asked {
                    replies[msg["id"]] = msg;
                    end = time.time() + self.timeout;
                    if len(replies) == len(asked) {
                        with call as r {
                            done = r.told == told;
                            r.wire = r.wire if not done else None;
                        }
                    }
                }
            }
        } finally {
            with call as r {
                r.wire = None;
            }
            if task.call == "" {
                over(running);
            }
            if s.shelf != "" {
                queue_at(tool_rooms, s.shelf, True);
            }
            if not done {
                s.line.wire.put(("stop", s.id, ""));
            }
            self.quiet(s);
        }
        last = lost if lost is not None else replies[asked[-1]];
        if "error" in last {
            raise failure(task.name, last, self.ways);
        }
        result = last.get("result") or {};
        ending = str(result.get("stopReason", "end_turn"));
        spent = [tokens_of(replies[n].get("result") or {}) for n in asked];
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
        if ending == "refusal" {
            raise ByError(task.name + ": the agent declined this task");
        }
        ended = ByEnd.ANSWERED;
        if ending == "max_tokens" or ending == "max_turn_requests" {
            ended = ByEnd.CUT;
        } elif ending == "cancelled" {
            ended = ByEnd.STOPPED;
        }
        yield ByEvent(kind=ByEventKind.DONE, text=whole, ended=ended);
    }
}

impl Acp.connect(task: Task) {
    self.tune(self.session_for(task), task);
}

impl Acp.close {
    with self.lock {
        line = self.line;
        self.leave();
        self.line = None;
    }
    if line is not None {
        line.ending.set();
    }
}

impl Acp.session_at(owner: str) -> Session | None {
    with self.lock {
        s = self.sessions.get(owner);
    }
    if s is not None and s.busy.acquire(blocking=False) {
        try {
            self.quiet(s);
        } finally {
            s.busy.release();
        }
    }
    return s;
}

impl Acp.models(owner: str) -> list[tuple[str, str]] {
    s = self.session_at(owner);
    return choices_of(option_of(s.options, "model")) if s is not None else [];
}

impl Acp.sign_in(key: bool) -> bool {
    line = self.ready();
    way = way_in(self.ways, key);
    if way == "" {
        return False;
    }
    got = self.call(line, "authenticate", {"methodId": way}, 60.0 if key else 600.0);
    if "error" in got {
        raise failure("sign_in", got, self.ways);
    }
    if key {
        self.by_key = way;
    }
    return True;
}

impl Acp.forget(owner: str) {
    with self.lock {
        self.lost.pop(owner, None);
        s = self.sessions.pop(owner, None);
    }
    if s is not None {
        queue_at(s.line.routes, s.id, True);
        if s.shelf != "" {
            tool_lists.pop(s.shelf);
        }
    }
}

impl Acp.session_of(owner: str) -> str {
    s = self.session_at(owner);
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
