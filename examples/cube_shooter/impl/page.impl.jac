impl start {
    link = GameView(
        window, new(URL, document.referrer).origin if document.referrer else ""
    );
    canvas: any = document.createElement("canvas");
    canvas.tabIndex = 0;
    canvas.setAttribute(
        "aria-label",
        "Cube Shooter. Move with WASD, aim with arrows or click to capture the mouse, "
        "fire with Space.",
    );
    label: any = document.createElement("div");
    label.id = "status";
    label.setAttribute("role", "status");
    document.getElementById("root").replaceChildren(canvas, label);
    label.textContent = "Loading Cube Shooter…";
    host = Bridge();
    url: any = new(URL, document.baseURI);
    player = Player(
        WebGPU(window, canvas), link, host, url.searchParams.get("flock") == "1"
    );
    try {
        file = await scene();
        response: any = await fetch(file.url());
        if not response.ok {
            raise RuntimeError(f"Scene download failed ({response.status})");
        }
        data: any = await response.arrayBuffer();
        await player.gpu.open(data);
        bind_na_host(init, host);
        player.game = await init(player.flock);
        await player.update(0);
        canvas.focus();
        label.textContent = "";
        player.listen();
        link.listen(
            describe=lambda -> any { return player.snapshot(); },
            command=lambda (msg: any) -> any { return player.command(msg); },
        );
        requestAnimationFrame(
            lambda (now: float) { asyncio.create_task(player.loop(now)); }
        );
    } except Exception as error {
        player.fail(error);
    }
}

impl Player.fail(error: any) {
    self.live = False;
    self.gpu.close();
    self.link.fail(str(error));
    document.getElementById("status").textContent = f"Cube Shooter stopped. {error}";
    console.error(error);
}

impl Player.clear {
    self.keys.clear();
    self.dx = 0.0;
    self.dy = 0.0;
    self.trigger = False;
}

impl Player.play(enabled: bool) {
    self.live = enabled;
    self.clear();
    self.clock = SequenceClock();
    self.previous = 0;
    self.last = 0.0;
    self.mark = 0.0;
    self.count = 0;
    if not enabled and self.gpu.pointer_locked() {
        document.exitPointerLock();
    }
    document.getElementById("status").textContent = ""
        if enabled
        else "Paused · P to play";
}

impl Player.lock(enabled: bool) {
    ok = await self.gpu.lock_pointer(enabled);
    if self.gpu.pointer_locked()
        and (not self.live or document.activeElement is not self.gpu.canvas)
    {
        document.exitPointerLock();
    } elif not ok and enabled {
        document.getElementById(
            "status"
        ).textContent = "Mouse capture unavailable. Aim with arrows.";
    } elif self.live {
        document.getElementById("status").textContent = "";
    }
}

impl Player.screen {
    if not await self.gpu.set_fullscreen(not self.gpu.fullscreen()) {
        document.getElementById("status").textContent = "Fullscreen unavailable";
    }
}

impl Player.listen {
    canvas: any = self.gpu.canvas;
    def key(e: any) {
        action = self.keys.key(e);
        if action == "capture" and self.live {
            asyncio.create_task(self.lock(not self.gpu.pointer_locked()));
        } elif action == "fullscreen" {
            asyncio.create_task(self.screen());
        } elif action == "pause" and not e.repeat {
            self.play(not self.live);
        } elif action == "home" {
            asyncio.create_task(self.command({"op": "home"}));
        } elif action == "fire" {
            self.trigger = True;
        }
    }
    def click(e: any) {
        if e.button == 0 {
            canvas.focus();
            if not self.live {
                self.play(True);
            }
            if not self.gpu.pointer_locked() {
                asyncio.create_task(self.lock(True));
            }
        }
    }
    def move_mouse(e: any) {
        if self.gpu.pointer_locked() {
            self.dx += e.movementX;
            self.dy += e.movementY;
        }
    }
    def blur(_e: any) {
        self.clear();
        if self.gpu.pointer_locked() {
            document.exitPointerLock();
        }
    }
    def capture(_e: any) {
        if not self.gpu.pointer_locked() {
            self.clear();
        }
    }
    canvas.addEventListener("keydown", key);
    canvas.addEventListener("keyup", key);
    canvas.addEventListener("mousedown", click);
    canvas.addEventListener("mousemove", move_mouse);
    canvas.addEventListener("blur", blur);
    window.addEventListener("blur", blur);
    document.addEventListener("pointerlockchange", capture);
}

impl Player.update(steps: int) {
    game = take(self.game);
    if game is None {
        return;
    }
    try {
        keys = self.keys;
        meta: any = self.gpu.plan.metadata;
        ptr = await frame(
            game,
            steps,
            1.0 / meta.hz,
            keys.axis("back", "forward"),
            keys.axis("left", "right"),
            keys.axis("turnRight", "turnLeft"),
            keys.axis("down", "up"),
            self.dx,
            self.dy,
            self.trigger or "fire" in keys.active.values(),
        );
        if steps {
            self.dx = 0.0;
            self.dy = 0.0;
            self.trigger = False;
        }
        self.tick += steps;
        self.points = await score(game);
        self.fired = await shots(game);
        size = await data_size(game);
        browser: any = window;
        self.render(new(browser.Float32Array, self.host.mem.buffer, ptr, size));
    } finally {
        self.game = game;
    }
}

impl Player.render(data: any) {
    gpu = self.gpu;
    meta: any = gpu.plan.metadata;
    trails = int(data[5]);
    end = data.length - 6 * trails;
    gpu.set_draw_count("Boxes", 36, (end - 6) // 12);
    gpu.patch(2, 0, data.subarray(6, end));
    gpu.set_draw_count("World lines", 6, meta.grid + trails);
    if trails {
        gpu.patch(0, 2 * meta.grid, data.subarray(end));
    }
    self.hud();
    self.camera = [data[0], data[1], data[2], data[3], data[4]];
    p: any = meta.projection;
    gpu.frame({
        "eye_x": data[0],
        "eye_y": data[1],
        "eye_z": data[2],
        "cy": Math.cos(data[3]),
        "sy": Math.sin(data[3]),
        "cp": Math.cos(data[4]),
        "sp": Math.sin(data[4]),
        "fx": p.fx,
        "fy": p.fy,
        "sz": p.sz,
        "offset": p.offset,
    });
}

impl Player.hud {
    gpu = self.gpu;
    if self.hud_rate == self.rate and self.hud_score == self.points {
        return;
    }
    self.hud_rate = self.rate;
    self.hud_score = self.points;
    reticle: any = gpu.track("reticle");
    gpu.patch(3, 0, reticle);
    first = reticle.length // 4;
    spacing: any = gpu.plan.metadata.spacing;
    for (row, labels) in [
        ("score", ["SCORE "] + list(str(self.points))),
        ("rate", list(str(self.rate)) + [" FPS"]),
    ] {
        x = 0.0;
        for text in labels {
            name = row + text;
            glyph: any = gpu.track(name);
            if name not in self.glyphs {
                self.glyphs[name] = glyph.slice();
            }
            moved: any = self.glyphs[name];
            for index in range(0, glyph.length, 8) {
                moved[index] = glyph[index] + x;
            }
            gpu.patch(3, first, moved);
            first += glyph.length // 4;
            x += spacing[text];
        }
    }
    gpu.set_draw_count("HUD", 6, first // 2);
}

impl Player.loop(now: float) {
    try {
        if self.gpu.error {
            raise RuntimeError(self.gpu.error);
        }
        if self.live {
            meta: any = self.gpu.plan.metadata;
            current = int(self.clock.position(now, meta.hz));
            steps = min(meta.limit, current - self.previous);
            self.previous = current;
            if steps {
                if self.last {
                    self.times.append(now - self.last);
                    if len(self.times) > 240 {
                        self.times.pop(0);
                    }
                }
                self.last = now;
                if self.mark and now - self.mark >= 250.0 {
                    self.rate = round(1000.0 * self.count / (now - self.mark));
                    self.count = 0;
                    self.mark = now;
                } elif not self.mark {
                    self.mark = now;
                }
                self.count += 1;
                await self.update(steps);
            }
        }
        requestAnimationFrame(
            lambda (stamp: float) { asyncio.create_task(self.loop(stamp)); }
        );
    } except Exception as error {
        self.fail(error);
    }
}

impl Player.command(msg: any) {
    try {
        if msg.op == "home" {
            old = take(self.game);
            if old is not None {
                await shutdown(old);
            }
            self.game = await init(self.flock);
            self.tick = 0;
            self.rate = 0;
            self.times.clear();
            self.play(self.live);
            await self.update(0);
        } elif msg.op == "play" and msg.value in ["Live", "Paused"] {
            self.play(msg.value == "Live");
        } elif msg.op == "step" and not self.live {
            await self.update(1);
        } elif msg.op == "capture" {
            await self.update(0);
            self.still = self.gpu.canvas.toDataURL("image/png");
        }
    } except Exception as error {
        self.fail(error);
    }
}

impl Player.snapshot -> any {
    stats = self.gpu.stats();
    times = sorted(self.times);
    stats["samples"] = len(times);
    stats["p95"] = times[(len(times) * 95 - 1) // 100] if times else 0.0;
    stats["history"] = self.times;
    shot = self.still;
    self.still = "";
    return {
        "name": "Cube Shooter",
        "world": "Cube Shooter",
        "items": [task.inspection for task in self.gpu.plan.passes],
        "commands": ["play", "step", "home", "capture"],
        "mode": "Live" if self.live else "Paused",
        "tick": self.tick,
        "time": self.tick,
        "recorded": self.tick,
        "length": max(1, self.tick),
        "fps": self.gpu.plan.metadata.hz,
        "target": "Boxes",
        "rules": "impl/world.impl.jac",
        "selection": "Boxes",
        "layer": "Boxes",
        "layers": ["Boxes", "World lines", "HUD"],
        "tracks": [],
        "events": [],
        "stats": stats,
        "capture": shot,
        "score": self.points,
        "shots": self.fired,
        "cameras": ["First person"],
        "camera": {
            "mode": "First person",
            "position": self.camera[:3],
            "yaw": self.camera[3],
            "pitch": self.camera[4],
        },
        "flock": self.flock,
    };
}
