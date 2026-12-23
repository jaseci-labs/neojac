impl stop(link: GameView, error: any) {
    link.fail(str(error));
    document.getElementById(
        "root"
    ).textContent = f"Beacon Sound could not play. {error}";
    console.error(error);
}

impl RockAtlas.write_rock(
    slot: int,
    x: int,
    y: int,
    width: int,
    height: int,
    data: int,
    level: int,
    plane: int,
) {
    rgba: any = new(window.Uint8Array, self.mem.buffer, data, 4 * width * height);
    self.player.tile(slot, x, y, width, height, rgba, level, plane);
}

impl RockAtlas.count_rock(
    resolution: int,
    size: int,
    capacity: int,
    resident: int,
    pending: int,
    loaded: int,
    evicted: int,
) {
    self.stats = {
        "resolution": resolution,
        "size": size,
        "capacity": capacity,
        "resident": resident,
        "pending": pending,
        "loaded": loaded,
        "evicted": evicted,
    };
}

impl start {
    link = GameView(
        window, new(URL, document.referrer).origin if document.referrer else ""
    );
    stage: any = document.getElementById("root");
    canvas: any = document.createElement("canvas");
    document.documentElement.classList.toggle("framed", window.parent is not window);
    gpu = WebGPU(window, canvas);
    try {
        stage.textContent = "Preparing the Beacon Sound tour…";
        file = await crossing();
        response: any = await fetch(file.url());
        if not response.ok {
            raise RuntimeError(f"Scene download failed ({response.status})");
        }
        data: any = await response.arrayBuffer();
        stage.textContent = "Preparing WebGPU pipelines…";
        await gpu.open(data);
        meta: any = gpu.plan.metadata;
        view: any = meta.view;
        objects = gpu.objects;
        if objects is None {
            raise ValueError("The scene pack has no placed objects");
        }
        actions = ActionMap(
            {
                "Enter": "launch",
                "Space": "pause",
                "KeyP": "pilot",
                "Home": "home",
                "KeyT": "tour",
                "KeyR": "replay",
                "ArrowLeft": "back",
                "ArrowRight": "next",
                "KeyW": "forward",
                "KeyS": "reverse",
                "KeyA": "left",
                "KeyD": "right",
                "KeyQ": "descend",
                "KeyE": "climb",
            },
            buttons=[
                (0, "launch"),
                (4, "descend"),
                (5, "climb"),
                (9, "pause"),
                (12, "forward"),
                (13, "reverse"),
                (14, "left"),
                (15, "right"),
            ],
            sticks=[(0, "left", "right"), (1, "forward", "reverse")],
        );
        rock = RockAtlas(gpu);
        bind_na_host(focus_rock, rock);
        show = Screening(
            gpu,
            link,
            ViewHistory(window, meta.pattern),
            ViewTargets(
                view.width,
                view.height,
                view.surface,
                view.shadow,
                view.paged,
                view.reflected,
            ),
            gpu.track("cutter"),
            gpu.track("mooring"),
            actions,
            objects,
            rock,
        );
        stage.replaceChildren(canvas);
        show.launch();
    } except Exception as error {
        gpu.close();
        stop(link, error);
    }
}

impl Screening.postinit {
    self.race = AirRace([]);
    self.heed(self.player.plan.metadata.yard);
    self.due = [];
}

impl Screening.heed(notes: any) {
    self.race.reroute([read_hoop(held) for held in notes.course]);
    if self.flying {
        self.mode = self.race.mode;
    }
    fresh = [int(order) for order in notes.orders];
    self.due.extend([
        k
        for (k, order) in enumerate(fresh)
        if k >= len(self.orders) or self.orders[k] != order
    ]);
    self.orders = fresh;
    self.position = -1.0;
}

impl Screening.direct(op: str, value: any) {
    try {
        cue: Cue | None = await direct_scene(op, JSON.stringify(value) or "null");
        if cue is None {
            return;
        }
        self.scene_commands = cue.commands;
        self.scene = JSON.parse(cue.state);
        self.objects.follow(cue.staging);
        self.heed(JSON.parse(cue.notes));
    } except Exception as error {
        if self.scene {
            self.scene.refused = f"the game's server did not answer: {error}";
        }
    }
}

impl Screening.items -> list[any] {
    return [gate.item() for gate in self.race.course] + self.passes;
}

impl Screening.launch {
    meta: any = self.player.plan.metadata;
    self.canopy = DetailPlan.decode(meta.trees);
    count = self.race.tape.capacity + 1;
    if self.cloth.length != count * meta.sails.count or self.buoy.length != count * 23 {
        raise ValueError("The animation tracks must span the flight recording");
    }
    setTimeout(lambda { self.direct("", None) }, 0);
    for task in self.player.plan.passes {
        item: any = task.inspection;
        item.behavior = meta.notes[task.name];
        item.file = meta.sources[task.name];
        self.passes.append(item);
    }
    for asset in meta.assets {
        self.passes.append(asset);
    }
    self.link.listen(
        describe=lambda -> any { return self.snapshot(); },
        command=lambda (msg: any) -> any { return self.command(msg); },
    );
    window.addEventListener(
        "keydown", lambda (e: any) { self.action(self.actions.key(e)); }
    );
    window.addEventListener("keyup", lambda (e: any) { self.actions.key(e); });
    window.addEventListener("blur", lambda { self.actions.clear(); });
    if window.parent is window {
        self.controls();
    }
    window.requestAnimationFrame(
        lambda (now: float) { asyncio.create_task(self.frame(now)); }
    );
}

impl Screening.controls {
    panel: any = document.createElement("div");
    panel.id = "transport";
    button: any = document.createElement("button");
    button.onclick = lambda {
        if self.mode == "Paused"
            and self.flying
            and self.tick == len(self.race.tape.frames)
            and self.tick > 0
        {
            self.play("Replay");
        } else {
            self.action("pause");
        }
        button.blur();
    };
    title: any = document.createElement("strong");
    title.textContent = "Beacon Sound";
    slider: any = document.createElement("input");
    slider.type = "range";
    slider.min = "0";
    slider.max = str(self.player.length - 1);
    slider.setAttribute("aria-label", "Playback tick");
    slider.oninput = lambda { self.seek(int(slider.value)); };
    fly: any = document.createElement("button");
    fly.onclick = lambda {
        self.action("tour" if self.flying else "launch");
        fly.blur();
    };
    panel.append(button, title, slider, document.createElement("span"), fly);
    document.getElementById("root").append(panel);
    self.panel = panel;
}

impl Screening.action(name: str) {
    if name == "launch" {
        self.launch_run();
    } elif name == "tour" {
        self.play("Sequence");
    } elif name == "pilot" {
        self.play("Pilot");
    } elif name == "replay" {
        self.play("Replay");
    } elif name == "pause" {
        self.play("Live" if self.mode == "Paused" else "Paused");
    } elif name in ["back", "next"] {
        self.seek(self.tick + (1 if name == "next" else -1));
    } elif name == "home" {
        self.seek(0);
    }
}

impl Screening.launch_run {
    self.race.tape.clear();
    self.race.seek(0);
    self.flying = True;
    self.play("Live");
}

impl Screening.cut {
    self.clock = SequenceClock(self.tick);
    self.temporal.reset();
    self.submitted = 0.0;
    self.position = -1.0;
    self.last = -1.0;
    self.completions = [];
    self.history = [];
    self.player.reset_timings();
}

impl Screening.play(mode: str) {
    if mode not in ["Paused", "Live", "Sequence", "Replay", "Pilot"] {
        return;
    }
    if mode == "Sequence" {
        self.flying = False;
        self.tick = 0;
    } elif mode == "Pilot" {
        self.flying = True;
    }
    if self.flying {
        self.race.begin(mode);
        self.tick = self.race.tape.tick;
    } elif mode == "Replay"
        or (mode != "Paused" and self.tick == self.player.length - 1)
    {
        self.tick = 0;
    }
    self.mode = mode;
    self.cut();
}

impl Screening.seek(tick: int) {
    self.mode = "Paused";
    if self.flying {
        self.race.seek(tick);
        self.tick = self.race.tape.tick;
    } else {
        self.tick = min(self.player.length - 1, max(0, tick));
    }
    self.cut();
}

impl Screening.advance(now: float) {
    race = self.race;
    controls = self.actions;
    frame = thrust_frame(
        controls.axis("left", "right"),
        controls.axis("descend", "climb"),
        controls.axis("reverse", "forward"),
    );
    dt = max(0.0, now - self.last) if self.last >= 0.0 else 0.0;
    self.last = now;
    for i in range(race.clock.advance(int(dt * 1000000))) {
        race.advance(frame);
        if race.mode == "Paused" {
            break;
        }
    }
    self.tick = race.tape.tick;
    self.mode = race.mode;
}

impl Screening.motion(tick: int) -> any {
    data = self.buoy;
    first = tick * 23;
    return {
        "position": [data[first + k] for k in [3, 7, 11]],
        "rotation": [data[first + k] for k in range(12, 16)],
        "velocity": [data[first + k] for k in range(16, 19)],
        "spin": [data[first + k] for k in range(19, 22)],
        "awake": bool(data[first + 22]),
    };
}

impl Screening.recorded(values: dict[str, float]) -> Perspective {
    return Perspective(
        values["eye_x"],
        values["eye_y"],
        values["eye_z"],
        math.atan2(values["sy"], values["cy"]),
        math.atan2(values["sp"], values["cp"]),
        2.0 * math.atan(1.0 / values["fy"]),
    );
}

impl Screening.view(
    position: float, settle: bool
) -> tuple[dict[str, float], set[str]] {
    race = self.race;
    tick = race.tape.tick;
    elapsed = (tick if self.flying else position) / race.clock.hz;
    values: dict[str, float] = {};
    hidden: set[str] = set();
    if not self.flying {
        (values, hidden) = self.player.sample(position);
    }
    eye = self.link.look(
        race.cockpit() if self.flying else self.recorded(values), self.player.canvas
    );
    if not self.flying and not self.link.finder.engaged() {
        self.rock.active = False;
        return (values, hidden);
    }
    await focus_rock(eye.x, eye.z, not self.rock.active, settle);
    self.rock.active = True;
    values.update(self.targets.parameters(eye, daylight(elapsed)));
    meta: any = self.player.plan.metadata;
    if self.flying {
        values["phase"] = elapsed;
        values["cleared"] = float(len(race.hits));
        for k in range(12) {
            values[f"Mooring.m{k}"] = self.buoy[tick * 23 + k];
        }
        count: int = meta.sails.count;
        self.player.patch(
            3, meta.sails.first, self.cloth.subarray(tick * count, (tick + 1) * count)
        );
    }
    return (
        values,
        self.canopy.hidden(eye, self.targets.height, meta.pixels, meta.minimum),
    );
}

impl Screening.show(values: dict[str, float], hidden: set[str], fresh: bool) {
    for copy in self.due {
        self.player.patch(
            3, copy * HOOP_POINTS, new(Float32Array, hoop_bands(self.orders[copy]))
        );
    }
    self.due = [];
    self.player.place();
    self.player.frame(values, hidden | self.objects.away, reset_history=fresh);
}

impl Screening.capture(tick: int) -> str {
    (values, hidden) = await self.view(tick, True);
    self.temporal.reset();
    for j in range(self.player.plan.metadata.still_samples) {
        self.temporal.advance(values);
        self.show(values, hidden, j == 0);
    }
    self.position = float(tick);
    self.temporal.reset();
    return self.player.canvas.toDataURL("image/png");
}

impl Screening.draw(position: float, measure: bool = False) {
    start: float = window.performance.now();
    series = self.completions;
    (values, hidden) = await self.view(position, not measure or self.position < 0.0);
    if not measure or position <= self.position {
        self.temporal.reset();
    }
    for (sine, cosine) in [("sy", "cy"), ("sp", "cp"), ("sa", "ca")] {
        length = window.Math.hypot(values[sine], values[cosine]);
        values[sine] /= length;
        values[cosine] /= length;
    }
    self.temporal.advance(values);
    self.show(values, hidden, self.temporal.sample == 1);
    self.position = position;
    self.pending += 1;
    def complete {
        self.pending -= 1;
        if measure and series is self.completions {
            series.append(window.performance.now() - start);
            if len(series) > 240 {
                series.pop(0);
            }
        }
    }
    self.player.device.queue.onSubmittedWorkDone().then(complete);
}

impl Screening.frame(now: float) {
    try {
        if self.player.error {
            raise RuntimeError(self.player.error);
        }
        hz: int = self.player.plan.metadata.fps;
        for name in self.actions.poll(window.navigator.getGamepads()) {
            self.action(name);
        }
        playing = self.mode != "Paused";
        if self.flying and playing {
            self.advance(now);
        }
        if self.pending < 2 {
            position = min(float(self.player.length - 1), self.clock.position(now, hz))
                if playing and not self.flying
                else float(self.tick);
            if position != self.position or self.link.finder.stale {
                await self.draw(position, measure=playing);
                self.tick = int(position + 0.5);
                if self.submitted and playing {
                    self.history.append(now - self.submitted);
                    if len(self.history) > 240 {
                        self.history.pop(0);
                    }
                }
                self.submitted = now;
            }
            if playing and not self.flying and position >= self.player.length - 1 {
                self.mode = "Paused";
            }
        }
        if self.panel {
            end = len(self.race.tape.frames) if self.flying else self.player.length - 1;
            self.panel.children[0].textContent = (
                "Replay" if self.tick == end and end > 0 else "Play"
            )
                if self.mode == "Paused"
                else "Pause";
            self.panel.children[1].textContent = self.race.objective()
                if self.flying
                else "Beacon Sound";
            self.panel.children[2].max = str(end);
            self.panel.children[2].value = str(self.tick);
            self.panel.children[3].textContent = f"{round(self.tick / hz, 1)} s";
            self.panel.children[4].textContent = "Tour" if self.flying else "Fly";
        }
        window.requestAnimationFrame(
            lambda (stamp: float) { asyncio.create_task(self.frame(stamp)); }
        );
    } except Exception as error {
        self.player.close();
        stop(self.link, error);
    }
}

impl Screening.command(msg: any) {
    value: any = getattr(msg, "value", None);
    if msg.op == "select" and any([it["id"] == value for it in self.items()]) {
        self.selection = str(value);
    } elif msg.op in self.scene_commands {
        await self.direct(str(msg.op), value);
    } elif msg.op == "play" {
        self.play(str(value));
    } elif msg.op == "recording" and self.race.valid(value) {
        self.race.tape.frames = [int(v) for v in value];
        self.flying = True;
        self.seek(0);
    } elif msg.op == "step" and self.flying {
        self.play("Paused");
        self.race.advance(13);
        self.tick = self.race.tape.tick;
    } elif msg.op == "camera" and value in ["Cockpit", "Dolly"] {
        self.flying = value == "Cockpit";
        self.seek(self.race.tape.tick if self.flying else 0);
    } elif msg.op in ["time", "seek"] and window.Number.isSafeInteger(value) {
        self.seek(int(value));
    } elif msg.op == "home" {
        self.seek(0);
    } elif msg.op == "pose"
        and value
        and window.Number.isSafeInteger(getattr(value, "tick", None))
    {
        if getattr(value, "mode", "") in ["Dolly", "Cockpit"] {
            self.flying = value.mode == "Cockpit";
            self.seek(int(value.tick));
        }
    } elif msg.op == "capture" {
        self.still = await self.capture(self.tick);
    } elif msg.op == "compare" and value {
        canvas: any = self.player.canvas;
        camera: any = getattr(value, "camera", None);
        size: any = getattr(value, "size", None);
        inputs: any = getattr(value, "inputs", None);
        cockpit = camera and getattr(camera, "mode", None) == "Cockpit";
        if window.Number.isSafeInteger(getattr(value, "tick", None))
            and value.tick >= 0
            and (
                (cockpit and self.race.valid(inputs) and value.tick <= len(inputs))
                or (
                    getattr(camera, "mode", None) == "Dolly"
                    and value.tick < self.player.length
                )
            )
            and getattr(value, "time", None) == value.tick
            and camera
            and getattr(camera, "tick", None) == value.tick
            and getattr(value, "layer", None) == "Lit"
            and not getattr(value, "isolated", False)
            and window.Array.isArray(size)
            and size.length == 2
            and size[0] == canvas.width
            and size[1] == canvas.height
        {
            saved = self.race;
            flight = self.flying;
            try {
                self.flying = cockpit;
                if self.flying {
                    self.race = AirRace(self.race.course);
                    self.race.tape.frames = [int(v) for v in inputs];
                    self.race.seek(int(value.tick));
                }
                self.matched = {
                    "tick": int(value.tick),
                    "capture": await self.capture(int(value.tick)),
                    "triangles": self.player.triangles,
                    "target": self.race.objective() if self.flying else "Beacon Sound",
                };
            } finally {
                self.flying = flight;
                self.race = saved;
                await self.draw(float(self.tick));
            }
        }
    }
}

impl Screening.snapshot -> any {
    meta: any = self.player.plan.metadata;
    items = self.items();
    for item in items {
        if item["id"] == "Headland" {
            if self.flying and self.rock.active {
                item["texturePages"] = self.rock.stats;
            } else {
                window.Reflect.deleteProperty(item, "texturePages");
            }
        }
        if item["id"] in ["Mooring", "Buoy"] {
            item["motion"] = self.motion(self.tick);
        }
    }
    stats = self.player.stats();
    times = sorted(self.history);
    finished = sorted(self.completions);
    stats["completion"] = {
        "samples": len(finished),
        "p95": finished[(len(finished) * 95 - 1) // 100] if finished else 0.0,
    };
    stats["history"] = self.history;
    stats["samples"] = len(times);
    stats["p95"] = times[(len(times) * 95 - 1) // 100] if times else 0.0;
    result: dict[str, any] = {
        "name": "Greywake",
        "world": "Beacon Sound" if self.flying else "Beacon Sound tour",
        "items": items,
        "commands": [
            "select",
            "camera",
            "recording",
            "play",
            "compare",
            "time",
            "seek",
            "pose",
            "home",
            "capture",
        ]
            + self.scene_commands
            + (["step"] if self.flying else []),
        "selection": self.selection,
        "mode": self.mode,
        "layers": ["Lit"],
        "layer": "Lit",
        "cameras": ["Dolly", "Cockpit"],
        "camera": {"mode": "Cockpit" if self.flying else "Dolly", "tick": self.tick},
        "tracks": [] if self.flying else meta.tracks,
        "inputs": self.race.tape.frames if self.flying and self.still else [],
        "path": self.race.path() if self.flying else [],
        "scenario": "Fly the channel",
        "tick": self.tick,
        "recorded": len(self.race.tape.frames)
            if self.flying
            else self.player.length - 1,
        "time": self.tick,
        "length": len(self.race.tape.frames) if self.flying else self.player.length - 1,
        "fps": meta.fps,
        "events": self.race.hits if self.flying else [],
        "stats": stats,
        "capture": self.still,
        "matched": self.matched,
        "rules": "impl/flight.impl.jac" if self.flying else "impl/beacon.tour.impl.jac",
        "target": self.race.objective() if self.flying else "Beacon Sound",
    };
    if self.flying {
        eye = self.race.cockpit();
        result["camera"] = {
            "mode": "Cockpit",
            "tick": self.tick,
            "x": eye.x,
            "y": eye.y,
            "z": eye.z,
            "pitch": eye.pitch,
            "yaw": eye.yaw,
            "zoom": 1.0 / eye.fov,
        };
    }
    if self.scene {
        result["scene"] = window.structuredClone(self.scene);
    }
    self.still = "";
    self.matched = None;
    return result;
}
