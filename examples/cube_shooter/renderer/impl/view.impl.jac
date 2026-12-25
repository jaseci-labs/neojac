impl Stage.install(plan: FramePlan) {
    plan.targets["display"].clear = [f32(v / 255.0) for v in [15, 18, 28, 255]];
    self.boxes.install(plan);
    grid = Geometry();
    grid.grid(20, 1.5, 0x373c4bff);
    self.grid_lines = len(grid.lines.points) // 6;
    for i in range(256) {
        grid.line(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0x78c8ffff);
    }
    Primitives(0, self.grid_lines + 256).install(plan, grid);
    self.overlay.install(plan);
}

impl Stage.crosshair(hud: RectBatch, width: float, height: float) {
    hud.rect(width * 0.5 - 8.0, height * 0.5 - 1.0, 16.0, 2.0, 0xe0f5ffff);
    hud.rect(width * 0.5 - 1.0, height * 0.5 - 8.0, 2.0, 16.0, 0xe0f5ffff);
}

impl cube_open -> View {
    seconds = float(os.environ.get("CUBE_SECONDS", "0"));
    flock = os.environ.get("CUBE_FLOCK", "0") == "1";
    hd = os.environ.get("CUBE_HD", "0") == "1";
    width = 1920 if hd else 960;
    height = 1080 if hd else 600;
    window = Inspector(
        width, height, "Jac Cube Shooter", depth=True, vsync=seconds == 0.0
    );
    gpu = window.gpu;
    try {
        view = View(window, gpu, seconds, flock, hud=RectBatch());
        view.stage.install(gpu);
        view.start = time.perf_counter();
        view.mark = view.start;
        view.last = view.start;
        view.completed = view.start;
        return view;
    } except Exception as err {
        window.close();
        gpu.close();
        raise err;
    }
}

impl cube_close(view: View) -> bool {
    try {
        view.gpu.finish();
        if view.seconds > 0.0 {
            elapsed = time.perf_counter() - view.start;
            if not view.count or elapsed < view.seconds {
                raise RuntimeError("benchmark ended early");
            }
            samples = sorted(view.intervals);
            n = view.count;
            gpu = view.gpu;
            print(
                f"DEVICE {gpu.adapter} driver {gpu.driver} software {gpu.software} "
                f"{gpu.width}x{gpu.height}",
            );
            print(
                f"FRAME_MS p50 {samples[(n - 1) // 2]} p95 "
                f"{samples[(95 * n - 1) // 100]} p99 {samples[(99 * n - 1) // 100]} "
                f"max {samples[-1]}",
            );
            for (name, ms) in gpu.timings(True).items() {
                print(f"GPU_MEAN_MS {name} {ms / n}");
            }
            print(
                f"BENCH_RESULT {view.count / elapsed} {1000.0 / samples[0]} "
                f"{view.count} {elapsed}",
            );
        }
    } finally {
        view.window.close();
        view.gpu.close();
    }
    return True;
}

impl cube_flock(view: View) -> bool {
    return view.flock;
}

impl View.input {
    gpu = self.gpu;
    tab = gpu.key("Tab");
    click = gpu.button(0);
    fullscreen = gpu.key("KeyF");
    if fullscreen and not self.fullscreen {
        gpu.set_fullscreen(not gpu.fullscreen());
    }
    locked = gpu.pointer_locked();
    if (tab and not self.tab) or (click and not self.click and not locked) {
        gpu.lock_pointer(not locked);
    }
    self.tab = tab;
    self.click = click;
    self.fullscreen = fullscreen;
    (mx, my) = gpu.cursor();
    self.dx = 0.0;
    self.dy = 0.0;
    if locked and gpu.pointer_locked() {
        self.dx = (self.mx - mx) * gpu.width / gpu.share * 0.12;
        self.dy = (self.my - my) * gpu.height / gpu.share * 0.12;
    }
    self.mx = mx;
    self.my = my;
}

impl cube_step(view: View) -> float {
    if not view.gpu.poll() or view.gpu.key("Escape") {
        return -1.0;
    }
    now = time.perf_counter();
    if view.count and view.seconds > 0.0 and now - view.start >= view.seconds {
        return -1.0;
    }
    step = now - view.last;
    view.last = now;
    if view.seconds == 0.0 {
        view.gpu.follow(step);
    }
    if not view.window.poll(step, view.state, view.command) {
        return -1.0;
    }
    view.input();
    view.boxes.clear();
    view.trails.clear();
    if view.paused {
        step = view.owed / 60.0;
        view.owed = 0;
    }
    view.ticks += int(step > 0.0);
    return step;
}

impl cube_key(view: View, key: int) -> bool {
    return key in CUBE_KEYS and view.gpu.key(CUBE_KEYS[key]);
}

impl cube_yaw(view: View) -> float {
    return view.dx;
}

impl cube_pitch(view: View) -> float {
    return view.dy;
}

impl cube_box(view: View, x: float, y: float, z: float, size: float, color: int) {
    view.boxes.append(f32(x));
    view.boxes.append(f32(y));
    view.boxes.append(f32(-z));
    view.boxes.append(f32(0));
    view.boxes.append(f32(size));
    view.boxes.append(f32(size));
    view.boxes.append(f32(size));
    view.boxes.append(f32(0));
    view.boxes.append(f32(((color >> 24) & 255) / 255.0));
    view.boxes.append(f32(((color >> 16) & 255) / 255.0));
    view.boxes.append(f32(((color >> 8) & 255) / 255.0));
    view.boxes.append(f32((color & 255) / 255.0));
}

impl cube_trail(
    view: View, x: float, y: float, z: float, vx: float, vy: float, vz: float
) {
    view.trails.append(f32(x));
    view.trails.append(f32(y));
    view.trails.append(f32(-z));
    view.trails.append(f32(x - vx * 0.12));
    view.trails.append(f32(y - vy * 0.12));
    view.trails.append(f32(vz * 0.12 - z));
}

impl View.complete {
    self.count += 1;
    now = time.perf_counter();
    if self.seconds > 0.0 {
        self.intervals.append((now - self.completed) * 1000.0);
        self.completed = now;
    }
    if now - self.mark >= 0.25 {
        self.fps = round((self.count - self.sample) / (now - self.mark));
        self.mark = now;
        self.sample = self.count;
    }
}

impl cube_present(
    view: View, x: float, y: float, z: float, yaw: float, pitch: float, score: int
) -> bool {
    view.stage.eye.x = x;
    view.stage.eye.y = y;
    view.stage.eye.z = -z;
    view.stage.eye.yaw = -yaw * math.pi / 180.0;
    view.stage.eye.pitch = pitch * math.pi / 180.0;
    hud = view.hud;
    hud.data.clear();
    width = view.gpu.width;
    height = view.gpu.height;
    view.stage.crosshair(hud, width / view.gpu.share, height / view.gpu.share);
    view.stage.font.draw(hud, f"{view.fps} FPS", 12.0, 12.0, 0x78c8ffff, 2.0);
    view.stage.font.draw(hud, f"SCORE {score}", 12.0, 34.0, 0xffffffff, 2.0);
    view.stage.boxes.submit(view.gpu, view.boxes);
    grid = view.stage.grid_lines;
    view.gpu.set_draw_count("World lines", 6, grid + len(view.trails) // 6);
    if view.trails {
        view.gpu.patch(0, 2 * grid, view.trails);
    }
    view.stage.overlay.submit(view.gpu, hud.data);
    view.gpu.frame(view.stage.eye.projection(width, height));
    view.score = score;
    view.complete();
    return True;
}

impl View.command(op: str, value: any) {
    if op == "play" and value in ["Live", "Paused"] {
        self.paused = value == "Paused";
    } elif op == "step" and self.paused {
        self.owed += 1;
    } elif op == "capture" {
        self.still = self.window.image();
    }
}

impl View.state -> dict[str, any] {
    eye = self.stage.eye;
    shot = self.still;
    self.still = "";
    notes = {
        "Boxes": "Draw the targets and the bullets",
        "World lines": "Draw the floor grid and the flock",
        "HUD": "Draw the crosshair, frame rate and score",
    };
    return {
        "name": "Cube Shooter",
        "world": "Cube Shooter",
        "items": [
            self.gpu.pipeline(task, "renderer/impl/view.impl.jac", notes[task.name])
            for task in self.gpu.passes
        ],
        "commands": ["play", "step", "capture"],
        "mode": "Paused" if self.paused else "Live",
        "tick": self.ticks,
        "time": self.ticks,
        "recorded": self.ticks,
        "length": max(1, self.ticks),
        "fps": 60,
        "target": "Boxes",
        "rules": "impl/world.impl.jac",
        "selection": "Boxes",
        "layer": "Boxes",
        "layers": list(notes),
        "tracks": [],
        "events": [],
        "capture": shot,
        "score": self.score,
        "cameras": ["First person"],
        "camera": {
            "mode": "First person",
            "position": [eye.x, eye.y, eye.z],
            "yaw": eye.yaw,
            "pitch": eye.pitch,
        },
    };
}
