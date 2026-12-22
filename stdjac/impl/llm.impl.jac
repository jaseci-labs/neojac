impl model_of(asker: LLM) -> dyn Model {
    (table, made) = bound_as("llm", asker);
    with _models_lock {
        if table not in _models {
            m: dyn Model = made;
            m.open(host());
            _models[table] = m;
        }
        return _models[table];
    }
}

impl on_usage(f: Callable[[ByUsage], None]) {
    _usage_hooks.append(f);
}

impl llm(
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
) -> LLM {
    return LLM(
        max_tokens=max_tokens,
        effort=effort,
        max_react_iterations=max_react_iterations,
        max_output_retries=max_output_retries,
        tools=tools,
        on_iteration=on_iteration,
        system_prompt=system_prompt,
        conversation=conversation,
        select=select,
        intent=intent,
        model=model,
    );
}

impl kind_most(kinds: dict[str, int], ctype: str) -> int {
    for said in [ctype, ctype.split("/")[0] + "/*", "*/*"] {
        if said in kinds {
            return kinds[said];
        }
    }
    return -1;
}

impl shown_files(call: ByCall, reads: Reads, names: list[str]) -> list[Part] {
    parts: list[Part] = [];
    if len(names) == 0 {
        return parts;
    }
    if len(reads.kinds) == 0 {
        raise ByError(
            f"{call.name}: it shows the model {len(call.files)} "
            f"{'file' if len(call.files) == 1 else 'files'}, and the model's plugin "
            f"reads none",
        );
    }
    if reads.files > 0 and len(call.files) > reads.files {
        raise ByError(
            f"{call.name}: it shows the model {len(call.files)} files, and the model "
            f"reads {reads.files} at most in one request",
        );
    }
    total = 0;
    for (name, held) in call.files.items() {
        f: File = held;
        most = kind_most(reads.kinds, f.ctype);
        if most < 0 {
            raise ByError(
                f"{call.name}: {name} is {f.ctype}, which the model does not read: it "
                f"reads {', '.join(sorted(reads.kinds.keys()))}",
            );
        }
        if f.size > most {
            raise ByError(
                f"{call.name}: {name} is {f.size} bytes of {f.ctype}, and the model "
                f"reads {most} at most",
            );
        }
        total += f.size;
        if reads.most > 0 and total > reads.most {
            raise ByError(
                f"{call.name}: its files are more than the {reads.most} bytes the "
                f"model reads in one request",
            );
        }
    }
    for name in names {
        f: File = call.files[name];
        parts.append(Part(kind=PartKind.TEXT, text=name + ":"));
        parts.append(
            Part(kind=PartKind.MEDIA, name=name, data=f.read(), ctype=f.ctype)
        );
    }
    return parts;
}

impl kept_message(m: Message) -> Message {
    return Message(role=m.role, parts=[p for p in m.parts if p.kind != PartKind.KEPT]);
}

impl opens_turn(m: Message) -> bool {
    return m.role == "user"
        and not any([p.kind == PartKind.TOOL_RESULT for p in m.parts]);
}

impl tool_args(raw: str) -> any {
    if raw == "" {
        return {};
    }
    try {
        return json.loads(raw);
    } except json.JSONDecodeError {
        return None;
    }
}

impl latest_turns(history: list[Message], most: int) -> list[Message] {
    cut = len(history);
    used = 0;
    for i in range(len(history) - 1, -1, -1) {
        m = history[i];
        used += sum([len(p.text) + len(p.input) + len(p.name) for p in m.parts]);
        if not opens_turn(m) {
            continue;
        }
        if used > most and cut < len(history) {
            break;
        }
        cut = i;
    }
    return history[cut:];
}

impl LLM.answer(call: ByCall, live: bool) -> Iterator[ByEvent] {
    system = call.doc;
    for k in call.arg_docs.keys() {
        system += "\n" + k + ": " + call.arg_docs[k];
    }
    if self.system_prompt != "" {
        system = self.system_prompt + "\n\n" + system;
    }
    system += "\n\nThe user message holds the arguments, as JSON.";
    if len(call.files) > 0 {
        system += " A file among them is an object that says its name here (\"file\"), "
            "its size and its type; each file follows the arguments, after its name.";
    }
    asked = model_of(self);
    running = begun(self.key);
    try {
        for event in (
            self.delegate(call, live, asked, system, running)
                if asked.does_tasks()
                else self.rounds(call, live, asked, system, running)
        ) {
            yield event;
        }
    } finally {
        over(running);
    }
}

impl LLM.rounds(
    call: ByCall, live: bool, asked: dyn Model, system: str, running: str
) -> Iterator[ByEvent] {
    kept = self.conversation;
    before: list[Message] = list(kept) if kept is not None else [];
    turn: list[Message] = [
        Message(
            role="user",
            parts=[Part(kind=PartKind.TEXT, text=json.dumps(call.args))]
                + shown_files(call, asked.reads(), list(call.files.keys())),
        ),
    ];
    tools = self.offered();
    named: dict[str, ByTool] = {t.name: t for t in self.tools};
    total = ByUsage();
    whole = "";
    tries = 0;
    steps = 0;
    finish = False;
    ended = ByEnd.ANSWERED;
    while True {
        began = time.time();
        got: ModelReply | None = None;
        heard = "";
        for event in asked.ask(
            ModelRequest(
                system=system,
                messages=before + turn,
                tools=tools,
                result_schema=None if live else call.result_schema,
                max_tokens=self.max_tokens,
                effort=self.effort,
                answer_now=finish,
                live=live,
                model=self.model,
            ),
        ) {
            if event.kind == ByEventKind.DONE {
                got = event.value;
            } elif is_stopping(running) {
                break;
            } elif live {
                heard += event.text if event.kind == ByEventKind.TEXT else "";
                self.saw(event);
                yield event;
            }
        }
        if got is None and is_stopping(running) {
            yield self.halted(call.name, whole + heard, live);
            return;
        }
        if got is None {
            raise ByError(call.name + ": the model gave no reply");
        }
        reply: ModelReply = got;
        used = reply.usage;
        used.requests = 1;
        used.seconds = time.time() - began;
        total.add(used);
        for hook in _usage_hooks {
            hook(used);
        }
        spent = ByEvent(kind=ByEventKind.USAGE, usage=used);
        self.saw(spent);
        yield spent;
        if reply.stop == Stop.REFUSED {
            raise ByError(call.name + ": the model declined this request");
        }
        said = reply.message;
        text = "".join([p.text for p in said.parts if p.kind == PartKind.TEXT]);
        whole += text;
        if text != "" and not live {
            self.saw(ByEvent(kind=ByEventKind.TEXT, text=text));
        }
        if is_stopping(running) {
            yield self.halted(call.name, whole, live);
            return;
        }
        uses = [p for p in said.parts if p.kind == PartKind.TOOL_CALL];
        if len(uses) > 0 {
            for u in uses {
                given = tool_args(u.input);
                asks = ByEvent(
                    kind=ByEventKind.TOOL_CALL,
                    tool=u.name,
                    call_id=u.id,
                    args=given if isinstance(given, dict) else {},
                );
                self.saw(asks);
                yield asks;
            }
            results: list[Part] = [];
            fresh: list[str] = [];
            for (r, gave) in self.run_tools(named, uses) {
                if gave is not None {
                    had = len(call.files);
                    value = call.shows(gave);
                    r.text = value if isinstance(value, str) else json.dumps(value);
                    fresh += list(call.files.keys())[had:];
                }
                results.append(r);
            }
            for (u, r) in zip(uses, results) {
                came = ByEvent(
                    kind=ByEventKind.TOOL_RESULT,
                    tool=u.name,
                    call_id=u.id,
                    result=r.text,
                    failed=r.failed,
                );
                self.saw(came);
                yield came;
            }
            turn.append(said);
            turn.append(
                Message(
                    role="user", parts=results + shown_files(call, asked.reads(), fresh)
                ),
            );
            if is_stopping(running) {
                yield self.halted(call.name, whole, live);
                return;
            }
            steps += 1;
            if steps >= self.max_react_iterations {
                finish = True;
                ended = ByEnd.ROUNDS;
            } elif self.on_iteration is not None {
                check: Callable[[
                    IterationContext,
                ], IterationAction] = self.on_iteration;
                if check(IterationContext(iteration=steps, usage=total))
                    == IterationAction.ABORT_WITH_SUMMARY
                {
                    finish = True;
                    ended = ByEnd.STOPPED;
                }
            }
            continue;
        }
        text = text.strip();
        if live {
            turn.append(said);
            if kept is not None {
                kept.extend([kept_message(m) for m in turn]);
            }
            if reply.stop == Stop.MAX_TOKENS {
                ended = ByEnd.CUT;
            }
            yield ByEvent(kind=ByEventKind.DONE, text=whole, ended=ended);
            return;
        }
        if text.startswith("```") {
            text = text.strip("`").removeprefix("json").strip();
        }
        try {
            if reply.stop == Stop.MAX_TOKENS {
                raise ValueError("the reply ran past max_tokens");
            }
            value: any = json.loads(text);
            result: any = call.decode(value) if call.decode is not None else value;
            turn.append(said);
            if kept is not None {
                kept.extend([kept_message(m) for m in turn]);
            }
            yield ByEvent(kind=ByEventKind.DONE, text=text, ended=ended, value=result);
            return;
        } except Exception as e {
            tries += 1;
            if tries > self.max_output_retries {
                raise ByError(
                    call.name
                        + ": the model's reply doesn't fit its result ("
                        + str(e)
                        + "): "
                        + text[:300],
                );
            }
            turn.append(said);
            turn.append(
                Message(
                    role="user",
                    parts=[
                        Part(
                            kind=PartKind.TEXT,
                            text="That didn't fit: "
                                + str(e)
                                + ". Reply with only the JSON.",
                        ),
                    ],
                ),
            );
        }
    }
}

impl LLM.delegate(
    call: ByCall, live: bool, worker: dyn Model, system: str, running: str
) -> Iterator[ByEvent] {
    if self.conversation is not None {
        raise ByError(
            call.name + ": a worker keeps its own session; conversation= is for models"
        );
    }
    prompt = json.dumps(call.args, ensure_ascii=False);
    if not live and call.result_schema is not None {
        prompt += "\n\n"
            "When you are done, end your reply with only JSON that fits this schema:\n"
            + json.dumps(call.result_schema);
    }
    files: list[Part] = [];
    if len(call.files) > 0 {
        files = shown_files(call, worker.reads(), list(call.files.keys()));
    }
    tries = 0;
    while True {
        if is_stopping(running) {
            yield self.halted(call.name, "", live);
            return;
        }
        began = time.time();
        text = "";
        ended = ByEnd.ANSWERED;
        for event in worker.work(
            Task(
                name=call.name,
                system=system,
                prompt=prompt,
                result_schema=None if live else call.result_schema,
                live=live,
                model=self.model,
                effort=self.effort,
                owner=self.key,
                call=running,
                resume=self.session,
                approve=self.allow,
                tools=self.offered(),
                files=files,
                run=lambda (name: str, raw: str) -> tuple[str, bool, list[Part]] {
                    return self.give(call, worker, name, raw);
                },
            ),
        ) {
            if event.kind != ByEventKind.DONE {
                self.saw(event);
            }
            if event.kind == ByEventKind.DONE {
                text = event.text;
                ended = event.ended;
            } elif event.kind == ByEventKind.USAGE {
                used: ByUsage = event.usage if event.usage is not None else ByUsage();
                used.requests = 1;
                used.seconds = time.time() - began;
                for hook in _usage_hooks {
                    hook(used);
                }
                yield ByEvent(kind=ByEventKind.USAGE, usage=used);
            } elif live {
                yield event;
            }
        }
        if live {
            yield ByEvent(kind=ByEventKind.DONE, text=text, ended=ended);
            return;
        }
        if ended == ByEnd.STOPPED {
            raise ByError(call.name + ": it was stopped before it finished");
        }
        try {
            if ended == ByEnd.CUT {
                raise ValueError("the reply ran past max_tokens");
            }
            value: any = last_json(text);
            result: any = call.decode(value) if call.decode is not None else value;
            yield ByEvent(kind=ByEventKind.DONE, text=text, ended=ended, value=result);
            return;
        } except Exception as e {
            tries += 1;
            if tries > self.max_output_retries {
                raise ByError(
                    call.name
                        + ": the worker's reply doesn't fit its result ("
                        + str(e)
                        + "): "
                        + text[-300:],
                );
            }
            prompt = "That didn't fit: " + str(e) + ". Reply with only the JSON.";
            files = [];
        }
    }
}

impl LLM.postinit {
    if self.key == "" {
        self.key = uuid.uuid4().hex;
    }
}

impl LLM.offered -> list[ModelTool] {
    return [ModelTool(name=t.name, doc=t.doc, schema=t.schema) for t in self.tools];
}

impl LLM.halted(name: str, text: str, live: bool) -> ByEvent {
    if not live {
        raise ByError(name + ": it was stopped before it finished");
    }
    return ByEvent(kind=ByEventKind.DONE, text=text, ended=ByEnd.STOPPED);
}

impl LLM.give(
    call: ByCall, worker: dyn Model, name: str, raw: str
) -> tuple[str, bool, list[Part]] {
    named: dict[str, ByTool] = {t.name: t for t in self.tools};
    use = Part(kind=PartKind.TOOL_CALL, name=name, input=raw);
    (r, gave) = self.run_tools(named, [use])[0];
    if gave is None {
        return (r.text, r.failed, []);
    }
    had = len(call.files);
    value = call.shows(gave);
    fresh = list(call.files.keys())[had:];
    return (
        value if isinstance(value, str) else json.dumps(value),
        False,
        shown_files(call, worker.reads(), fresh) if len(fresh) > 0 else [],
    );
}

impl LLM.allow(ask: Approval) -> bool {
    return False;
}

impl LLM.saw(event: ByEvent) {}

impl LLM.connect {
    model_of(self).connect(
        Task(
            name=type(self).__name__,
            system="",
            prompt="",
            model=self.model,
            effort=self.effort,
            owner=self.key,
            resume=self.session,
            tools=self.offered(),
        ),
    );
}

impl LLM.tell(text: str) -> bool {
    return Handle(self.key).tell(text);
}

impl LLM.stop {
    Handle(self.key).stop();
}

impl LLM.close {
    model_of(self).close();
}

impl LLM.models -> list[tuple[str, str]] {
    return model_of(self).models(self.key);
}

impl LLM.sign_in(key: bool = False) -> bool {
    return model_of(self).sign_in(key);
}

impl LLM.reset {
    model_of(self).forget(self.key);
    self.session = "";
}

impl LLM.session_id -> str {
    got = model_of(self).session_of(self.key);
    return got if got != "" else self.session;
}

impl last_json(text: str) -> any {
    said = text.strip();
    try {
        return json.loads(said);
    } except json.JSONDecodeError {}
    fence = said.rfind("```");
    if fence > 0 {
        start = said.rfind("```", 0, fence);
        if start >= 0 {
            inside = said[start + 3:fence];
            if inside.startswith("json") {
                inside = inside[4:];
            }
            try {
                return json.loads(inside.strip());
            } except json.JSONDecodeError {}
        }
    }
    reader = json.JSONDecoder();
    for i in range(len(said) - 1, -1, -1) {
        if said[i] == "{" or said[i] == "[" {
            try {
                (value, end) = reader.raw_decode(said, i);
                if said[end:].strip().strip("`").strip() == "" {
                    return value;
                }
            } except json.JSONDecodeError {}
        }
    }
    raise ValueError("no JSON at the end of the reply");
}

impl LLM.invoke(call: ByCall) -> any {
    for event in self.answer(call, False) {
        if event.kind == ByEventKind.DONE {
            return event.value;
        }
    }
    raise ByError(call.name + ": the model gave no answer");
}

impl LLM.stream(call: ByCall) -> Iterator[ByEvent] {
    return self.answer(call, True);
}

impl LLM.choose(choice: ByChoice) -> list[int] {
    least = 1;
    most = 1;
    if isinstance(self.select, int) {
        count: int = self.select;
        least = count;
        most = count;
    } elif isinstance(self.select, tuple) {
        bounds: tuple[int, int] = self.select;
        (least, most) = bounds;
    } else {
        raise ByError(
            choice.name
                + ": select is a number of ways, or a (least, most) pair of them",
        );
    }
    many = len(choice.options);
    most = min(most, many);
    least = min(least, most);
    if many == 0 or most <= 0 {
        return [];
    }
    said = "Choose which of the options a walker moves to next, by their numbers."
        + f" Choose at least {least} and at most {most} of them, the most useful first.";
    if self.intent != "" {
        said += "\nWhat the choice is for: " + self.intent;
    }
    picked: list[int] = self.invoke(
        ByCall(
            name=choice.name,
            doc=said,
            args={"walker": choice.asker, "at": choice.at, "options": choice.options},
            arg_docs={
                "walker": "The walker's own state.",
                "at": "The node the walker is at.",
                "options": "Where it may go: each option's number, the node there, and "
                    "the edges that lead to it, each with what its type means.",
            },
            files=choice.files,
            result_schema={"type": "array", "items": {"type": "integer"}},
            decode=None,
        ),
    );
    out: list[int] = [];
    for i in picked {
        if isinstance(i, int)
            and 0 <= i
            and i < many
            and i not in out
            and len(out) < most
        {
            out.append(i);
        }
    }
    return out;
}

impl LLM.run_tools(named: dict[str, ByTool], uses: list[Part]) -> list[tuple[Part, Shown
    | None]] {
    out: list[tuple[Part, Shown | None]] = [];
    k = 0;
    while k < len(uses) {
        j = k;
        while j < len(uses)
            and uses[j].name in named
            and not named[uses[j].name].alone
        {
            j += 1;
        }
        if j - k >= 2 {
            tasks = [flow run_tool(&named[u.name], u.id, u.input) for u in uses[k:j]];
            out.extend([wait t for t in tasks]);
        } else {
            j = k + 1;
            use = uses[k];
            if use.name in named {
                out.append(run_tool(&named[use.name], use.id, use.input));
            } else {
                missing = Part(
                    kind=PartKind.TOOL_RESULT,
                    id=use.id,
                    text="no such tool",
                    failed=True,
                );
                out.append((missing, None));
            }
        }
        k = j;
    }
    return out;
}

impl run_tool(tool: &ByTool, call_id: str, raw: str) -> tuple[Part, Shown | None] {
    out = Part(kind=PartKind.TOOL_RESULT, id=call_id);
    given = tool_args(raw);
    if given is None {
        out.text = "the tool was not run: its arguments are not JSON";
        out.failed = True;
        return (out, None);
    }
    try {
        return (out, tool.call(given));
    } except Exception as e {
        out.text = "the tool failed: " + str(e);
        out.failed = True;
    }
    return (out, None);
}
