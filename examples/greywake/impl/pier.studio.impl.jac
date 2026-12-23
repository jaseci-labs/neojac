impl Captain.valid_pose(value: any) -> bool {
    return isinstance(value, dict)
        and value.get("mode") in ["Player", "Fly", "Dolly", "Orbit", "Map"]
        and isinstance(value.get("center"), list)
        and len(value["center"]) == 3
        and all([
            (isinstance(n, int) or isinstance(n, float))
                and math.isfinite(float(f32(n)))
            for n in value["center"]
        ])
        and all([
            (isinstance(value.get(k), int) or isinstance(value.get(k), float))
                and math.isfinite(float(f32(value[k])))
            for k in ["distance", "pitch", "azimuth"]
        ]);
}

impl Captain.restore(value: any) {
    point: any = value["center"];
    self.aim.move(float(point[0]), float(point[1]), float(point[2]));
    self.view = str(value["mode"]);
    self.radius = max(2.0, min(180.0, float(value["distance"])));
    self.pitch = float(value["pitch"]);
    self.azimuth = float(value["azimuth"]);
}

impl Captain.valid(inputs: any) -> bool {
    return isinstance(inputs, list)
        and len(inputs) <= self.tape.capacity
        and all([isinstance(v, int) and -4 <= int(v) <= 4 for v in inputs]);
}

impl Captain.command(op: str, value: any) {
    if op == "play" and value in ["Live", "Paused", "Pilot", "Replay", "Sequence"] {
        self.play(str(value));
    } elif op == "step" {
        if self.tape.tick < len(self.tape.frames) {
            self.seek(self.tape.tick + 1);
        } elif not self.trip.won {
            self.play("Live");
            self.step();
            self.play("Paused");
        }
    } elif op == "seek" and isinstance(value, int) {
        self.seek(int(value));
    } elif op == "time" and isinstance(value, int) {
        self.play("Paused");
        self.ticks = max(0, min(960, int(value)));
    } elif op == "recording" and self.valid(value) {
        self.seek(0);
        self.trip.fork();
        self.tape.frames = [int(v) for v in value];
    } elif op == "select" and isinstance(value, str) {
        self.choose(str(value));
    } elif op == "frame" {
        self.frame_item();
    } elif op == "isolate" and self.chosen in self.items {
        self.isolated = not self.isolated;
    } elif op == "layer"
        and value in ["Lit", "Bounds", "Wireframe", "Physics", "Streaming"]
    {
        self.layer = str(value);
    } elif op == "camera" and value in ["Orbit", "Map", "Player", "Fly", "Dolly"] {
        self.view = str(value);
    } elif op == "home" {
        self.home();
    } elif op == "pose" and self.valid_pose(value) {
        self.restore(value);
    } elif op == "capture" {
        self.capture = True;
    } elif op == "compare"
        and isinstance(value, dict)
        and self.valid(value.get("inputs"))
        and self.valid_pose(value.get("camera"))
        and isinstance(value.get("selection"), str)
        and self.valid_selection(str(value["selection"]), bool(value.get("isolated")))
        and value.get("layer") in ["Lit", "Bounds", "Wireframe", "Physics", "Streaming"]
        and isinstance(value.get("isolated"), bool)
        and isinstance(value.get("tick"), int)
        and 0 <= int(value["tick"]) <= len(value["inputs"])
        and isinstance(value.get("time"), int)
        and 0 <= int(value["time"]) <= self.tape.capacity
        and isinstance(value.get("size"), list)
    {
        self.comparison = value;
    }
}

impl Captain.compare(view: Inspector, take: any) -> dict[str, any] {
    game = self.trip;
    camera = self.pose();
    selection = self.chosen;
    layer = self.layer;
    isolated = self.isolated;
    ticks = self.ticks;
    try {
        self.trip = Trial();
        self.trip.start();
        self.trip.seek(int(take["tick"]), [int(n) for n in take["inputs"]]);
        self.restore(take["camera"]);
        self.chosen = str(take["selection"]);
        self.layer = str(take["layer"]);
        self.isolated = bool(take["isolated"]);
        self.ticks = int(take["time"]);
        self.draw(view.gpu, False);
        return {
            "tick": self.trip.tick,
            "target": self.trip.target(),
            "capture": view.image(),
            "triangles": view.stats()["triangles"],
        };
    } finally {
        self.trip = game;
        self.restore(camera);
        self.chosen = selection;
        self.layer = layer;
        self.isolated = isolated;
        self.ticks = ticks;
        self.draw(view.gpu, False);
    }
}

impl Captain.state(view: Inspector) -> dict[str, any] {
    self.draw(view.gpu, False);
    p = self.trip;
    pipelines: list[any] = [];
    for task in view.gpu.passes {
        (path, behavior) = self.passes[task.name];
        pipelines.append(view.gpu.pipeline(task, path, behavior));
    }
    packet = self.overview(p, self.mode, len(self.tape.frames), pipelines);
    packet["commands"] = [
        "play",
        "seek",
        "step",
        "time",
        "select",
        "isolate",
        "camera",
        "home",
        "frame",
        "pose",
        "layer",
        "capture",
        "compare",
        "recording",
    ];
    packet["scenario"] = "Harbor approach";
    packet["rules"] = "impl/course.impl.jac";
    packet["checkpoints"] = len(p.saves);
    packet["physics"] = {
        "bodies": p.solver.bodies(),
        "colliders": p.solver.colliders(),
        "tiles": p.solver.tiles(),
        "contacts": [
            {"tick": c.tick, "id": c.other, "speed": c.speed}
            for c in p.contacts
        ],
    };
    if self.capture {
        self.capture = False;
        packet["capture"] = view.image();
        packet["inputs"] = self.tape.frames;
    }
    request: any = self.comparison;
    self.comparison = None;
    if request is not None and request["size"] == [view.gpu.width, view.gpu.height] {
        packet["matched"] = self.compare(view, request);
    }
    return packet;
}
