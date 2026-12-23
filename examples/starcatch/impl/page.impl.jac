impl failure(link: GameView, error: any) {
    link.fail(str(error));
    document.getElementById(
        "root"
    ).textContent = f"Star Catch could not continue. {error}";
    console.error(error);
}

impl start {
    link = GameView(
        window, new(URL, document.referrer).origin if document.referrer else ""
    );
    canvas: any = document.createElement("canvas");
    gpu = WebGPU(window, canvas);
    try {
        file = await scene();
        response: any = await fetch(file.url());
        if not response.ok {
            raise RuntimeError(f"Scene download failed ({response.status})");
        }
        data: any = await response.arrayBuffer();
        await gpu.open(data);
        document.getElementById("root").replaceChildren(canvas);
        Board(gpu, link).launch();
    } except Exception as error {
        gpu.close();
        failure(link, error);
    }
}

impl Board.launch {
    canvas: any = self.gpu.canvas;
    canvas.setAttribute("aria-label", "Move the paddle to catch the falling star");
    canvas.addEventListener("pointermove", lambda (e: any) { self.steer(e); });
    canvas.addEventListener("pointerdown", lambda (e: any) { self.steer(e); });
    def key(e: any) {
        if e.code == "KeyR" {
            self.command("home");
        } elif e.code == "Space" {
            e.preventDefault();
            if not e.repeat {
                self.command("play", "Paused" if self.playing else "Live");
            }
        }
    }
    window.addEventListener("keydown", key);
    self.show();
    self.link.listen(
        describe=lambda -> any { return self.snapshot(); },
        command=lambda (msg: any) {
            self.command(msg.op, getattr(msg, "value", None));
        },
    );
    window.requestAnimationFrame(lambda (now: float) { self.frame(now); });
}

impl Board.steer(e: any) {
    rect: any = self.gpu.canvas.getBoundingClientRect();
    if rect.width > 0 and e.isPrimary {
        self.mouse = (e.clientX - rect.left) / rect.width;
    }
}

impl Board.draw(
    name: str, first: int, x: float = 0.0, y: float = 0.0, colors: bool = True
) -> int {
    points: any = self.gpu.track(name);
    if colors {
        self.gpu.patch(1, first, self.gpu.track(name + ".colors"));
    }
    if x or y {
        if name not in self.shapes {
            self.shapes[name] = points.slice();
        }
        moved: any = self.shapes[name];
        dx = x * 2.0 / self.gpu.canvas.width;
        dy = y * 2.0 / self.gpu.canvas.height;
        for i in range(0, points.length, 2) {
            moved[i] = points[i] + dx;
            moved[i + 1] = points[i + 1] + dy;
        }
        self.gpu.patch(0, first, moved);
    } else {
        self.gpu.patch(0, first, points);
    }
    return first + points.length // 2;
}

impl Board.show {
    fresh = self.score < 0;
    if fresh {
        self.draw("sky", 0);
    }
    first = self.gpu.track("sky").length // 2;
    star = self.star;
    at = self.draw("star", first, float(star.x), float(star.y), fresh);
    at = self.draw("paddle", at, star.paddle, 0.0, fresh);
    if self.score != star.score {
        self.score = star.score;
        document.title = f"Star Catch   /   Streak {self.score}";
        spacing: any = self.gpu.plan.metadata.spacing;
        at = self.draw("label", at);
        x = spacing["STREAK "];
        for digit in str(self.score) {
            at = self.draw(digit, at, x);
            x += spacing[digit];
        }
        self.gpu.set_draw_count("Canvas", at);
    }
    self.gpu.frame({});
}

impl Board.frame(now: float) {
    try {
        if self.gpu.error {
            raise RuntimeError(self.gpu.error);
        }
        if self.playing {
            meta: any = self.gpu.plan.metadata;
            current = int(self.clock.position(now, meta.hz));
            steps = min(meta.limit, current - self.previous);
            self.previous = current;
            self.star.advance(self.mouse, steps);
            self.tick += steps;
            self.show();
            if self.last {
                self.times.append(now - self.last);
                if len(self.times) > 240 {
                    self.times.pop(0);
                }
            }
            self.last = now;
        }
        window.requestAnimationFrame(lambda (stamp: float) { self.frame(stamp); });
    } except Exception as error {
        self.gpu.close();
        failure(self.link, error);
    }
}

impl Board.command(op: str, value: any = None) {
    if op == "home" {
        self.tick = 0;
        self.star = Drop();
        self.mouse = 0.5;
        self.previous = 0;
        self.last = 0.0;
        self.clock = SequenceClock();
        self.show();
    } elif op == "play" and value in ["Live", "Paused"] {
        self.playing = value == "Live";
        self.clock = SequenceClock();
        self.previous = 0;
        self.last = 0.0;
    } elif op == "step" and not self.playing {
        self.star.advance(self.mouse, 1);
        self.tick += 1;
        self.show();
    } elif op == "capture" {
        self.show();
        self.shot = self.gpu.canvas.toDataURL("image/png");
    }
}

impl Board.snapshot -> any {
    stats = self.gpu.stats();
    times = sorted(self.times);
    stats["samples"] = len(times);
    stats["p95"] = times[(len(times) * 95 - 1) // 100] if times else 0.0;
    stats["history"] = self.times;
    shot = self.shot;
    self.shot = "";
    return {
        "name": "Star Catch",
        "world": "Star Catch",
        "items": [self.gpu.plan.passes[0].inspection],
        "commands": ["play", "step", "home", "capture"],
        "mode": "Live" if self.playing else "Paused",
        "tick": self.tick,
        "time": self.tick,
        "recorded": self.tick,
        "length": max(1, self.tick),
        "fps": self.gpu.plan.metadata.hz,
        "target": "Canvas",
        "cameras": ["Canvas"],
        "camera": {
            "mode": "Canvas",
            "width": self.gpu.canvas.width,
            "height": self.gpu.canvas.height,
        },
        "rules": "impl/drop.impl.jac",
        "selection": "Canvas",
        "layer": "Canvas",
        "layers": ["Canvas"],
        "tracks": [],
        "events": [],
        "stats": stats,
        "capture": shot,
        "score": self.star.score,
        "star": [self.star.x, self.star.y],
        "paddle": self.star.paddle,
    };
}
