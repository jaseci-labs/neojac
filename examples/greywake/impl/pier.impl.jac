impl Captain.open(gpu: FrameGraph, mute: bool) {
    self.prepare(self.trip);
    channel(gpu, self.models, self.land);
    self.overlay.install(gpu);
    if not mute {
        self.bell = self.mixer.load(BELL);
        if not self.mixer.listen() {
            print(
                "Audio device unavailable. Checkpoint sounds disabled.", file=sys.stderr
            );
        }
    }
}

impl Captain.place(id: str, now: Motion) {
    part = self.models.by_id[id];
    at = now.pose;
    q = at.rotation;
    part.position.move(at.x, at.y, at.z);
    part.orient(q[0], q[1], q[2], q[3]);
}

impl Captain.panel(width: int, height: int) -> Panel {
    panel = Panel(width, height);
    size = max(2.0, float(round(height / 260)));
    low = height - 16.0 * size;
    room = self.fleet;
    said = f"{self.trip.target()}   {self.trip.tick / 60:.2f} s";
    if room is not None {
        said = f"{said}   {room.line('Enter')}" if room.streams else room.line("Enter");
    } elif self.view not in ["Player", "Fly"] {
        said = "WASD or the left stick to sail   P Pilot   T Replay   M Map";
    }
    panel.text(said, width / 2, low, 9.0 * size, align="center");
    return panel;
}

impl Captain.join(url: str, code: str) {
    room = Fleet(connect(url), time.monotonic());
    room.board(code);
    self.fleet = room;
    self.view = "Player";
}

impl Captain.leave {
    if self.fleet is not None {
        self.fleet.close();
        self.fleet = None;
    }
    self.rivals = {};
    for part in self.models.parts {
        if part.kind == "Opponent" {
            part.active = False;
        }
    }
}

impl Captain.regatta(room: Fleet) {
    if not room.streams {
        return;
    }
    if not self.rivals {
        self.seek(0);
        self.trip.fork();
        self.tape.frames = [];
        self.view = "Player";
        self.shown = 0;
        self.rivals = {i: Trial() for i in range(len(room.streams)) if i != room.lane};
    }
    behind = room.tick - self.shown;
    for i in range(min(behind, 1 + behind // 6)) {
        move = room.streams[room.lane][self.shown];
        if not self.trip.won {
            passed = self.trip.lit;
            self.tape.record(move);
            self.trip.input(move);
            if passed < self.trip.lit {
                self.chime();
            }
        }
        for (lane, rival) in self.rivals.items() {
            rival.input(room.streams[lane][self.shown]);
        }
        self.shown += 1;
    }
    self.ticks = self.shown;
    for (lane, rival) in self.rivals.items() {
        part = self.models.by_id[f"rival{lane}"];
        part.active = lane in room.lanes;
        self.place(part.id, rival.boat());
    }
}

impl Captain.draw(gpu: FrameGraph, present: bool = True) {
    self.place("launch", self.trip.boat());
    self.place("freight", self.trip.load());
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
        lines = [f32(x) for x in self.trip.lines(GUIDES)];
    } elif self.layer == "Bounds" {
        lines = [f32(x) for x in self.outline()];
    }
    gpu.set_draw_count("Guides", len(lines) // 3);
    if lines {
        gpu.patch(3, 0, lines);
    }
    self.overlay.submit(
        gpu,
        (
            self.panel(gpu.width, gpu.height)
                if present
                else Panel(gpu.width, gpu.height)
        ).canvas,
    );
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
    room = self.fleet;
    if room is not None and controls.pressed("leave") {
        self.leave();
        self.seek(self.trip.tick);
    } elif room is not None and controls.pressed("start") {
        room.start();
    } elif room is not None
        and any([controls.pressed(n) for n in ["reset", "pause", "pilot", "replay"]])
    {
        self.view = "Player";
    } elif controls.pressed("reset") {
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
        and room is None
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
    if room is not None {
        steer = round(controls.axis("left", "right"));
        motor = round(controls.axis("astern", "ahead"));
        room.update(int(steer + 3 * motor), time.monotonic());
        self.regatta(room);
        if room.phase in ["Racing", "Countdown"] {
            self.mode = "Live";
        } elif self.mode == "Live" {
            self.mode = "Paused";
        }
    } elif self.mode != "Paused" {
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

impl play(flags: any) {
    view = Inspector(int(flags.width), int(flags.height), "Greywake", depth=True);
    player = Captain();
    gpu = view.gpu;
    try {
        player.open(gpu, bool(flags.mute));
        if flags.join is not None {
            player.join(str(flags.join), str(flags.room));
        } elif flags.pilot {
            player.play("Pilot");
        }
        def state -> dict[str, any] {
            return player.state(view);
        }
        def command(op: str, value: any) {
            player.command(op, value);
        }
        last = time.perf_counter_ns();
        while gpu.poll() and not gpu.key("Escape") {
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
        player.leave();
        player.mixer.close();
        view.close();
        gpu.close();
    }
}

impl sail {
    parser = argparse.ArgumentParser(
        prog="launch", description="Race the Greywake harbor course."
    );
    parser.add_argument("--mute", action="store_true", help="disable audio output");
    parser.add_argument("--width", type=int, default=1280);
    parser.add_argument("--height", type=int, default=720);
    parser.add_argument(
        "--host",
        nargs=2,
        metavar=("ADDRESS", "PORT"),
        help="host races for other boats",
    );
    ways = parser.add_mutually_exclusive_group();
    ways.add_argument("--pilot", action="store_true", help="start the automatic pilot");
    ways.add_argument("--join", metavar="URL", help="race at a ws:// address");
    parser.add_argument(
        "--room", metavar="CODE", default="", help="the race to join, or a new one"
    );
    flags: any = parser.parse_args(sys.argv[1:]);
    if flags.host is not None {
        try {
            port = int(flags.host[1]);
        } except ValueError {
            parser.error("expected an integer port");
        }
        host(str(flags.host[0]), port);
        return;
    }
    play(flags);
}
