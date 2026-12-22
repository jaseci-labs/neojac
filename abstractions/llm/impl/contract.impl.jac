impl ByUsage.add(more: ByUsage) {
    if more.requests > 0 {
        mine = self.cost;
        theirs = more.cost;
        if self.requests == 0 {
            self.cost = theirs;
        } elif mine is None or theirs is None {
            self.cost = None;
        } else {
            self.cost = mine + theirs;
        }
    }
    self.requests += more.requests;
    self.input_tokens += more.input_tokens;
    self.output_tokens += more.output_tokens;
    self.cache_read_tokens += more.cache_read_tokens;
    self.cache_write_tokens += more.cache_write_tokens;
    self.seconds += more.seconds;
    if more.model != "" {
        self.model = more.model;
    }
}

impl Model.does_tasks -> bool {
    return False;
}

impl Model.work(task: Task) -> Iterator[ByEvent] {
    raise ByError(
        task.name + ": this model is asked in rounds, and does no whole task"
    );
}

impl Model.connect(task: Task) {}

impl Model.forget(owner: str) {}

impl Model.session_of(owner: str) -> str {
    return "";
}

impl Model.models(owner: str) -> list[tuple[str, str]] {
    return [];
}

impl Model.sign_in(key: bool) -> bool {
    return False;
}

impl Model.close {}

impl begun(key: str) -> str {
    call = uuid.uuid4().hex;
    calls[call] = Shared[Running](Running(key=key));
    return call;
}

impl over(call: str) {
    calls.pop(call);
}

impl running_at(call: str) -> Shared[Running] | None {
    try {
        return calls[call];
    } except KeyError {
        return None;
    }
}

impl is_stopping(call: str) -> bool {
    held = running_at(call);
    if held is None {
        return False;
    }
    with held as r {
        return r.stopping;
    }
}

impl Handle.stop {
    for call in calls.snapshot().values() {
        with call as r {
            first = r.key == self.key and not r.stopping;
            r.stopping = r.stopping or first;
            wire = r.wire;
            at = r.at;
        }
        if first and wire is not None {
            wire.put(("stop", at, ""));
        }
    }
}

impl Handle.tell(text: str) -> bool {
    for call in calls.snapshot().values() {
        with call as r {
            wire = r.wire;
            at = r.at;
            heard = r.key == self.key and r.hears and not r.stopping;
            r.told += 1 if heard and wire is not None else 0;
        }
        if heard and wire is not None {
            wire.put(("tell", at, text));
            return True;
        }
    }
    return False;
}
