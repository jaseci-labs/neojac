impl Helm.handle(msg: any) {
    w = self.world;
    op: str = msg.op;
    arg: any = getattr(msg, "value", None);
    if op == "select" and w.items.has(arg) {
        w.chosen = arg;
        w.layers();
    } elif op == "camera" and arg in ["Orbit", "Player", "Map", "Fly", "Dolly"] {
        w.view = arg;
    } elif op == "home" {
        w.home();
    } elif op == "frame" {
        w.frame_item();
    } elif op == "isolate" {
        w.isolated = not w.isolated;
        w.layers();
    } elif op == "layer"
        and arg in ["Lit", "Bounds", "Wireframe", "Physics", "Streaming"]
    {
        w.layer = arg;
        w.layers();
    } elif op == "pose" {
        w.restore(arg);
    } elif op == "compare" {
        self.compare(arg);
        return;
    } elif op == "capture" {
        w.draw();
        self.shot = w.renderer.domElement.toDataURL("image/jpeg", 0.88);
        return;
    } elif op == "play" and arg in ["Live", "Pilot", "Paused", "Sequence", "Replay"] {
        if arg == "Replay" and w.trip.tick >= len(self.past) {
            self.seek(0);
        }
        self.play(arg);
    } elif op == "recording"
        and Array.isArray(arg)
        and len(arg) <= 36000
        and all([
            isinstance(v, int) and v == Math.floor(v) and abs(v) <= 4
            for v in arg
        ])
    {
        self.seek(0);
        w.trip.fork();
        self.past = arg;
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
    if self.dirty {
        w.draw();
    }
    r: any = w.renderer.info;
    shot = self.shot;
    self.shot = "";
    matched: any = self.matched;
    self.matched = None;
    times = sorted(self.samples);
    return {
        "name": "Greywake",
        "world": "North Reach",
        "selection": w.chosen,
        "items": w.describe(),
        "mode": self.mode,
        "camera": w.pose(),
        "layer": w.layer,
        "isolated": w.isolated,
        "target": p.target(),
        "tick": p.tick,
        "recorded": len(self.past),
        "fps": 60,
        "time": w.ticks,
        "length": 960,
        "events": p.hits,
        "path": [
            {
                "name": gate.name,
                "id": f"mark{i}",
                "tick": p.hits[i] if i < p.lit else -1,
                "current": i == p.lit,
            }
            for (i, gate) in enumerate(p.route)
        ],
        "tracks": [
            {"name": "Beacon sweep", "id": "light", "start": 0, "end": 960},
            {"name": "Dolly in", "id": "light", "start": 0, "end": 480},
            {"name": "Arc to dock", "id": "mark3", "start": 480, "end": 960},
            {"name": "Harbor bell", "id": "mark3", "start": 480, "end": 570},
            {"name": "Wind waves", "id": "sea", "start": 0, "end": 960},
        ],
        "cameras": ["Orbit", "Map", "Player", "Fly", "Dolly"],
        "layers": ["Lit", "Bounds", "Wireframe", "Physics", "Streaming"],
        "commands": [
            "play",
            "seek",
            "step",
            "camera",
            "home",
            "frame",
            "layer",
            "isolate",
            "pose",
            "time",
            "select",
            "recording",
            "compare",
            "capture",
        ],
        "scenario": "Harbor approach",
        "rules": "impl/voyage.impl.jac",
        "capture": shot,
        "matched": matched,
        "inputs": self.past if shot != "" else [],
        "physics": p.basin.inspect(),
        "streaming": w.streaming(),
        "checkpoints": len(p.saves),
        "stats": {
            "triangles": r.render.triangles,
            "draws": r.render.calls,
            "geometry": r.memory.geometries,
            "samples": len(times),
            "history": self.samples,
            "resolution": [w.renderer.domElement.width, w.renderer.domElement.height],
            "p95": times[int(Math.ceil(len(times) * 0.95)) - 1]
                if len(times) > 0
                else 0,
        },
    };
}

impl Helm.compare(take: any) {
    w = self.world;
    if not take
        or not w.items.has(take.selection)
        or not Array.isArray(take.inputs)
        or len(take.inputs) > 36000
        or not all([
            (isinstance(v, int) and v == Math.floor(v)) and abs(v) <= 4
            for v in take.inputs
        ])
        or not (isinstance(take.tick, int) and take.tick == Math.floor(take.tick))
        or take.tick < 0
        or take.tick > len(take.inputs)
        or not (isinstance(take.time, int) and take.time == Math.floor(take.time))
        or not Array.isArray(take.size)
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
    aspect: float = w.camera.aspect;
    viewport: any = w.renderer.getSize(new(w.api.Vector2));
    ratio: float = w.renderer.getPixelRatio();
    chosen = w.chosen;
    ticks = w.ticks;
    layer = w.layer;
    alone = w.isolated;
    preview = Basin(engine=trip.basin.engine);
    preview.open();
    try {
        w.trip = Voyage(basin=preview, route=trip.route);
        for packed in take.inputs[:take.tick] {
            w.trip.input(packed);
        }
        w.restore(take.camera);
        w.chosen = take.selection;
        w.ticks = take.time;
        w.layer = take.layer;
        w.isolated = take.isolated;
        w.layers();
        w.camera.aspect = take.size[0] / take.size[1];
        w.camera.updateProjectionMatrix();
        w.renderer.setDrawingBufferSize(take.size[0], take.size[1], 1);
        w.draw();
        self.matched = {
            "capture": w.renderer.domElement.toDataURL("image/jpeg", 0.88),
            "triangles": w.renderer.info.render.triangles,
            "draws": w.renderer.info.render.calls,
            "target": w.trip.target(),
            "tick": w.trip.tick,
        };
    } finally {
        w.trip = trip;
        preview.close();
        w.restore(camera);
        w.camera.aspect = aspect;
        w.camera.updateProjectionMatrix();
        w.renderer.setDrawingBufferSize(viewport.x, viewport.y, ratio);
        w.chosen = chosen;
        w.ticks = ticks;
        w.layer = layer;
        w.isolated = alone;
        w.layers();
        w.draw();
    }
}
