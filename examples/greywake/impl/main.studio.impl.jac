impl Helm.handle(msg: any) {
    w = self.world;
    op: str = msg.op;
    arg: any = getattr(msg, "value", None);
    if self.fleet
        and op in ["play", "step", "seek", "time", "recording", "crew", "compare"]
    {
        return;
    }
    if op == "select" and isinstance(arg, str) {
        w.choose(arg);
    } elif op == "camera" and arg in ["Orbit", "Player", "Map", "Fly", "Dolly"] {
        w.view = arg;
    } elif op == "home" {
        w.home();
    } elif op == "frame" {
        w.frame_item();
    } elif op == "isolate" and w.chosen in w.items {
        w.isolated = not w.isolated;
    } elif op == "layer"
        and arg in ["Lit", "Bounds", "Wireframe", "Physics", "Streaming"]
    {
        w.layer = arg;
    } elif op == "pose" {
        w.restore(arg);
    } elif op == "compare" {
        self.compare(arg);
        return;
    } elif op == "capture" {
        w.draw();
        self.shot = w.renderer.canvas.toDataURL("image/jpeg", 0.88);
        return;
    } elif op == "play" and arg in ["Live", "Pilot", "Paused", "Sequence", "Replay"] {
        if arg == "Replay" and w.trip.tick >= len(self.past) {
            self.seek(0);
        }
        self.play(arg);
    } elif op == "recording" and self.valid_log(arg) {
        self.clear_rivals();
        self.seek(0);
        w.trip.fork();
        self.past = arg;
    } elif op == "crew" and arg and self.valid_crew(arg) {
        self.clear_rivals();
        self.load_crew(arg);
        self.seek(0);
    } elif op == "seek" and isinstance(arg, int) {
        self.seek(arg);
    } elif op == "time" and isinstance(arg, int) {
        self.play("Paused");
        w.ticks = max(0, min(960, arg));
    } elif op == "step" {
        if w.trip.tick < len(self.past) {
            self.seek(w.trip.tick + 1);
        } elif not w.trip.won {
            self.play("Live");
            self.step();
            self.play("Paused");
        }
    }
    self.dirty = True;
}

impl Helm.snapshot -> any {
    w = self.world;
    p = w.trip;
    self.hud.hidden = self.link.host != "" and w.view != "Player";
    if self.dirty {
        w.draw();
    }
    r = w.renderer.stats();
    shot = self.shot;
    self.shot = "";
    matched: any = self.matched;
    self.matched = None;
    times = sorted(self.samples);
    pipelines: list[any] = [];
    for task in w.renderer.plan.passes {
        item: any = task.inspection;
        (path, behavior) = w.passes[task.name];
        item.file = path;
        item.behavior = behavior;
        pipelines.append(item);
    }
    packet = w.overview(p, self.mode, len(self.past), pipelines);
    packet.update({
        "commands": [
            "camera",
            "home",
            "frame",
            "layer",
            "isolate",
            "pose",
            "select",
            "capture",
        ]
            + (
                []
                    if self.fleet
                    else [
                        "play",
                        "seek",
                        "step",
                        "time",
                        "recording",
                        "crew",
                        "compare",
                    ]
            ),
        "scenario": "Harbor approach",
        "rules": "impl/course.impl.jac",
        "capture": shot,
        "matched": matched,
        "inputs": self.past if shot != "" else [],
        "crew": [
            {"index": rival.lane, "tick": rival.trip.tick, "inputs": rival.past}
            for rival in self.rivals
            if rival.model.active
        ]
            if shot
            else [],
        "network": self.network(),
        "physics": p.basin.inspect(),
        "checkpoints": len(p.saves),
        "stats": {
            "gpu": r["gpu"],
            "renderer": r["renderer"],
            "triangles": r["triangles"],
            "draws": r["draws"],
            "geometry": r["geometry"],
            "samples": len(times),
            "history": self.samples,
            "resolution": [w.renderer.canvas.width, w.renderer.canvas.height],
            "p95": times[int(Math.ceil(len(times) * 0.95)) - 1]
                if len(times) > 0
                else 0,
        },
    });
    return packet;
}

impl Helm.compare(take: any) {
    w = self.world;
    if not take
        or not isinstance(getattr(take, "selection", None), str)
        or not w.valid_selection(take.selection, getattr(take, "isolated", False))
        or not w.valid_pose(getattr(take, "camera", None))
        or getattr(take, "layer", None) not in [
            "Lit",
            "Bounds",
            "Wireframe",
            "Physics",
            "Streaming",
        ]
        or not isinstance(getattr(take, "isolated", None), bool)
        or not self.valid_log(getattr(take, "inputs", None))
        or not self.valid_crew(getattr(take, "crew", None) or [])
        or not window.Number.isSafeInteger(getattr(take, "tick", None))
        or take.tick < 0
        or take.tick > len(take.inputs)
        or not window.Number.isSafeInteger(getattr(take, "time", None))
        or not Array.isArray(getattr(take, "size", None))
        or len(take.size) != 2
        or not all([
            (isinstance(v, int) and v == Math.floor(v)) and v > 0 and v <= 8192
            for v in take.size
        ])
        or take.size[0] * take.size[1] > 16777216
    {
        return;
    }
    trip = w.trip;
    camera: any = w.pose();
    width: int = w.renderer.canvas.width;
    height: int = w.renderer.canvas.height;
    chosen = w.chosen;
    ticks = w.ticks;
    layer = w.layer;
    alone = w.isolated;
    preview = Basin(engine=trip.basin.engine);
    preview.open();
    saved_inputs = self.past;
    saved_samples = self.samples;
    saved_mode = self.mode;
    previous = self.rivals;
    active = [r.model.active for r in previous];
    for rival in previous {
        rival.model.active = False;
    }
    self.rivals = [];
    try {
        crew: any = getattr(take, "crew", None) or [];
        self.load_crew(crew);
        for (i, rival) in enumerate(self.rivals) {
            rival.trip.seek(crew[i].tick, rival.past);
            self.place(rival);
        }
        w.trip = Voyage(basin=preview, route=trip.route);
        for packed in take.inputs[:take.tick] {
            w.trip.input(packed);
        }
        w.restore(take.camera);
        w.chosen = take.selection;
        w.ticks = take.time;
        w.layer = take.layer;
        w.isolated = take.isolated;
        w.renderer.resize(take.size[0], take.size[1]);
        w.draw();
        self.past = take.inputs;
        self.samples = [];
        self.mode = "Paused";
        self.shot = w.renderer.canvas.toDataURL("image/jpeg", 0.88);
        candidate: any = self.snapshot();
        self.matched = {
            "proposal": candidate,
            "capture": candidate["capture"],
            "triangles": w.renderer.triangles,
            "draws": w.renderer.draws,
            "target": w.trip.target(),
            "tick": w.trip.tick,
        };
    } finally {
        self.past = saved_inputs;
        self.samples = saved_samples;
        self.mode = saved_mode;
        self.clear_rivals();
        self.rivals = previous;
        for (i, rival) in enumerate(previous) {
            rival.model.active = active[i];
            self.place(rival);
        }
        w.trip = trip;
        preview.close();
        w.restore(camera);
        w.renderer.resize(width, height);
        w.chosen = chosen;
        w.ticks = ticks;
        w.layer = layer;
        w.isolated = alone;
        w.draw();
    }
}
