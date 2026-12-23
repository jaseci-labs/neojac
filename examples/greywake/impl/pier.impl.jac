impl Captain.open(gpu: FrameGraph, mute: bool) {
    self.trip.start();
    self.prepare(self.trip);
    channel(gpu, self.models, self.land);
    if not mute {
        self.bell = self.mixer.wave(BELL);
        if not self.mixer.listen() {
            print(
                "Audio device unavailable. Checkpoint sounds disabled.", file=sys.stderr
            );
        }
    }
}

impl Captain.place(id: str, cargo: bool) {
    part = self.models.by_id[id];
    (x, y, z) = self.trip.solver.position(cargo);
    (a, b, c, d) = self.trip.solver.orientation(cargo);
    part.position.move(x, y, z);
    part.orient(a, b, c, d);
}

impl Captain.draw(gpu: FrameGraph, present: bool = True) {
    self.place("launch", False);
    self.place("freight", True);
    values = self.update(self.trip, gpu.width / gpu.height);
    for (name, count) in self.layers().items() {
        gpu.set_draw_count(name, count);
    }
    for cell in self.land.entered {
        gpu.patch(1, cell.first, [f32(x) for x in cell.rows()]);
    }
    scene = self.models;
    wings = scene.by_id["wings"];
    gpu.patch(0, wings.first, [f32(x) for x in wings.vertices]);
    gpu.patch(0, scene.count + wings.first, [f32(x) for x in wings.normals]);
    gpu.patch(0, 3 * scene.count, [f32(x) for x in scene.matrices()]);
    lines: list[f32] = [];
    if self.layer == "Physics" and not self.isolated {
        geometry = self.trip.solver.lines();
        lines = [geometry[usize(i)] for i in range(int(geometry.len()))];
    } elif self.layer == "Bounds" {
        lines = [f32(x) for x in self.outline()];
    }
    gpu.set_draw_count("Guides", len(lines) // 3);
    if lines {
        gpu.patch(3, 0, lines);
    }
    gpu.frame(values, present=present);
}

impl Captain.seek(tick: int) {
    self.mode = "Paused";
    self.clock.reset();
    self.trip.seek(tick, self.tape.frames);
    self.tape.seek(self.trip.tick);
    self.ticks = self.trip.tick;
}

impl Captain.play(mode: str) {
    if mode in ["Live", "Pilot"] {
        if mode == "Pilot" or self.trip.won {
            self.seek(0);
        }
        self.trip.fork();
        self.tape.frames = self.tape.frames[:self.tape.tick];
        self.view = "Player";
        self.isolated = False;
    } elif mode == "Replay" {
        self.seek(0);
        self.view = "Player";
    } elif mode == "Sequence" {
        self.view = "Dolly";
    }
    self.mode = mode;
    self.clock.reset();
}

impl Captain.chime {
    if self.mixer.online {
        self.mixer.play(0, self.bell, Sound());
    }
}

impl Captain.step {
    if self.mode == "Sequence" {
        self.ticks = (self.ticks + 1) % 960;
        if self.ticks == 480 {
            self.chime();
        }
        return;
    }
    p = self.trip;
    if self.mode == "Replay" {
        if self.tape.tick >= len(self.tape.frames) {
            self.play("Paused");
            return;
        }
        packed = self.tape.next();
    } else {
        if p.won or self.tape.tick >= self.tape.capacity {
            self.play("Paused");
            return;
        }
        steer = round(self.controls.axis("left", "right"));
        motor = round(self.controls.axis("astern", "ahead"));
        packed = p.pilot() if self.mode == "Pilot" else int(steer + 3 * motor);
        self.tape.record(packed);
    }
    passed = p.lit;
    p.input(packed);
    if passed < p.lit {
        self.chime();
    }
    self.ticks = p.tick;
    if p.won {
        self.play("Paused");
    }
}

impl Captain.poll(gpu: FrameGraph, elapsed: int) {
    controls = self.controls;
    gpu.controls(controls);
    if controls.pressed("reset") {
        self.seek(0);
    } elif controls.pressed("pause") {
        self.play("Live" if self.mode == "Paused" else "Paused");
    } elif controls.pressed("pilot") {
        self.play("Pilot");
    } elif controls.pressed("replay") {
        self.play("Replay");
    } elif controls.pressed("focus") {
        self.frame_item();
    } elif controls.pressed("map") {
        self.view = "Player" if self.view == "Map" else "Map";
    } elif self.view != "Fly"
        and self.mode != "Live"
        and any([controls.pressed(n) for n in ["left", "right", "ahead", "astern"]])
    {
        self.play("Live");
    }
    (x, y) = gpu.cursor();
    if gpu.button(0) {
        if self.dragging {
            dx = x - self.last_x;
            dy = y - self.last_y;
            self.moved += abs(dx) + abs(dy);
            if self.moved > 0.004 {
                self.view = "Orbit";
                self.azimuth -= dx * 4.0;
                self.pitch = max(-1.45, min(1.45, self.pitch + dy * 3.0));
            }
        } else {
            self.moved = 0.0;
        }
        self.dragging = True;
        self.last_x = x;
        self.last_y = y;
    } elif self.dragging {
        self.dragging = False;
        if self.moved <= 0.004 {
            self.select_at(2 * x - 1, 1 - 2 * y);
        }
    }
    travel = min(elapsed, 75000000) * 0.000000016;
    if self.view == "Fly" {
        self.fly(
            travel * controls.axis("astern", "ahead"),
            travel * controls.axis("left", "right"),
        );
    }
    zoom = controls.axis("closer", "farther");
    if zoom {
        self.radius = max(2.0, min(180.0, self.radius + zoom * travel));
    }
    if self.mode != "Paused" {
        for i in range(self.clock.advance(elapsed)) {
            if self.mode == "Paused" {
                break;
            }
            self.step();
        }
    }
    gpu.title(
        f"Greywake    {self.mode}    {self.trip.target()}    {self.trip.tick / 60:.2f} "
        f"s    WASD sail    P Pilot    T Replay    Space Pause    R Reset",
    );
}

impl sail {
    parser = argparse.ArgumentParser(
        prog="launch", description="Race the Greywake harbor course."
    );
    parser.add_argument("--mute", action="store_true", help="disable audio output");
    parser.add_argument(
        "--pilot", action="store_true", help="start the automatic pilot"
    );
    parser.add_argument("--width", type=int, default=1280);
    parser.add_argument("--height", type=int, default=720);
    flags = parser.parse_args(sys.argv[1:]);
    view = Inspector(int(flags.width), int(flags.height), "Greywake", depth=True);
    player = Captain();
    gpu = view.gpu;
    try {
        player.open(gpu, bool(flags.mute));
        if flags.pilot {
            player.play("Pilot");
        }
        def state -> dict[str, any] {
            return player.state(view);
        }
        def command(op: str, value: any) {
            player.command(op, value);
        }
        last = time.perf_counter_ns();
        while gpu.poll() and not gpu.key(256) {
            now = time.perf_counter_ns();
            if not view.poll((now - last) / 1000000000, state, command) {
                break;
            }
            player.poll(gpu, now - last);
            last = now;
            player.draw(gpu);
        }
        gpu.finish();
    } finally {
        player.mixer.close();
        view.close();
        gpu.close();
    }
}
