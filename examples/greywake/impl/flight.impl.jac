impl coast_height(x: float, z: float) -> float {
    dx = x + 12.0;
    dz = z - 3.0;
    ridge = 5.0 - math.sqrt(0.23 * dx * dx + 0.28 * dz * dz);
    bank = 0.46 * (-x - 14.0) - 0.006 * z * z;
    far = 0.24 * (z - 46.0) + 5.0 * math.cos(x * 0.12 + 1.0) - 5.0;
    cape = 0.44 * (x - 25.0) - 0.009 * (z - 23.0) * (z - 23.0);
    rock = max(max(ridge, bank), max(far, cape));
    height = min(4.15, ridge)
        if ridge > 3.6
        else rock
            + 0.68 * math.sin(1.7 * x + 0.3 * z)
            + 0.52 * math.sin(1.18 * z - 0.72 * x)
            + 0.21 * math.cos(3.4 * x + z)
            + 0.91 * math.sin(0.54 * x - 0.22 * z);
    outer = max(0.0, abs(x) - 54.0, abs(z - 23.0) - 54.0);
    if outer <= 0.0 {
        return height;
    }
    height = max(-8.0, height - 0.031 * outer * outer);
    if z > 65.0 {
        for row in range(3) {
            center = 100.0 + row * 60.0 + 6.0 * math.cos(x * 0.14);
            summit = (10.0 + row * 7.0)
                * (
                    1.0
                    + 0.45 * math.sin(0.058 * x + row)
                    + 0.3 * math.cos(0.135 * x - 0.65 * row)
                    + 0.15 * math.sin(0.6 * x + 4.0 * row)
                );
            ridge = summit - abs(z - center) * 0.8 - 0.5 * max(0.0, abs(x) - 190.0);
            height = max(height, ridge);
        }
    }
    return height;
}

impl Hoop.item -> dict[str, any] {
    return {
        "id": self.id,
        "name": self.name,
        "kind": "Checkpoint",
        "region": "Air course",
        "position": [self.x, self.y, self.z],
        "materials": [],
        "triangles": 768,
        "behavior": "Signal bands mark the next gate. Fly north through the pulsing "
            "cyan hoop. W/S controls forward thrust, A/D lateral thrust and Q/E "
            "altitude.",
        "file": "impl/flight.impl.jac",
    };
}

impl Hoop.note -> dict[str, any] {
    return {
        "id": self.id,
        "name": self.name,
        "at": [self.x, self.y, self.z],
        "radius": self.radius,
        "facing": list(self.facing),
        "pitch": self.pitch,
    };
}

impl read_hoop(held: any) -> Hoop {
    (at, facing) = (held["at"], held["facing"]);
    return Hoop(
        str(held["id"]),
        str(held["name"]),
        float(at[0]),
        float(at[1]),
        float(at[2]),
        float(held["radius"]),
        (float(facing[0]), float(facing[1]), float(facing[2])),
        float(held["pitch"]),
    );
}

impl hoop_bands(ordinal: int) -> list[float] {
    out: list[float] = [];
    for k in range(48) {
        for j in range(8) {
            out.extend([float(ordinal), k * math.pi / 24, 1.0 if k % 12 < 2 else 0.0]);
        }
    }
    return out;
}

impl AirRace.move(input_frame: int) {
    side = input_frame % 3 - 1;
    lift = (input_frame // 3) % 3 - 1;
    thrust = input_frame // 9 - 1;
    b = self.ship;
    b.advance(1.0 / self.clock.hz, side * 23.0, lift * 14.0, thrust * 33.0, 3.0);
    b.plane(1.0, 0.0, 0.0, -6.0, 0.15, 0.1);
    b.plane(-1.0, 0.0, 0.0, -15.0, 0.15, 0.1);
    b.plane(0.0, 0.0, 1.0, -34.0, 0.15, 0.1);
    b.plane(0.0, 0.0, -1.0, -60.0, 0.15, 0.1);
    b.plane(0.0, -1.0, 0.0, -22.0, 0.15, 0.1);
    b.plane(0.0, 1.0, 0.0, max(0.24, coast_height(b.x, b.z)), 0.12, 0.2);
    if len(self.hits) < len(self.course) {
        gate = self.course[len(self.hits)];
        (nx, ny, nz) = gate.facing;
        if b.passes(gate.x, gate.y, gate.z, nx, ny, nz, gate.radius) {
            self.hits.append(self.tape.tick);
        }
    }
}

impl AirRace.auto_input -> int {
    gate = self.course[len(self.hits)];
    b = self.ship;
    dx = gate.x - b.x - b.vx / 3;
    dy = gate.y - b.y - b.vy / 3;
    return 22
        + int(dx > 0.06)
        - int(dx < -0.06)
        + 3 * (int(dy > 0.04) - int(dy < -0.04));
}

impl AirRace.can_advance -> bool {
    return len(self.hits) < len(self.course) and self.tape.tick < self.tape.capacity;
}

impl AirRace.advance(input_frame: int) {
    if not self.can_advance() {
        self.mode = "Paused";
        return;
    }
    if self.mode == "Replay"
        or (self.mode == "Paused" and self.tape.tick < len(self.tape.frames))
    {
        if self.tape.tick == len(self.tape.frames) {
            self.mode = "Paused";
            return;
        }
        self.move(self.tape.next());
        if self.tape.tick == len(self.tape.frames) {
            self.mode = "Paused";
        }
    } else {
        move = self.auto_input() if self.mode == "Pilot" else input_frame;
        self.tape.record(move);
        self.move(move);
    }
    if not self.can_advance() {
        self.mode = "Paused";
    }
}

impl AirRace.seek(tick: int) {
    self.mode = "Paused";
    self.clock.reset();
    target = max(0, min(tick, len(self.tape.frames)));
    self.tape.seek(0);
    self.ship = Body(0.0, 6.0, -30.0, 1.0, 0.32);
    self.hits = [];
    while self.tape.tick < target {
        self.move(self.tape.next());
    }
}

impl AirRace.reroute(course: list[Hoop]) {
    mode = self.mode;
    self.course = course;
    self.seek(self.tape.tick);
    if mode == "Sequence" or self.can_advance() {
        self.mode = mode;
    }
}

impl AirRace.begin(mode: str) {
    if mode == "Pilot" or (mode == "Live" and not self.can_advance()) {
        self.tape.clear();
        self.seek(0);
    } elif mode == "Replay" and self.tape.tick == len(self.tape.frames) {
        self.seek(0);
    }
    self.mode = mode;
}

impl AirRace.objective -> str {
    if len(self.hits) == len(self.course) {
        return f"Finished in {round(self.hits[-1] / self.clock.hz, 2)} s";
    }
    return f"{len(self.hits) + 1}/{len(self.course)} · "
        f"{self.course[len(self.hits)].name}";
}

impl AirRace.path -> list[dict[str, any]] {
    out: list[dict[str, any]] = [];
    for (k, gate) in enumerate(self.course) {
        out.append({
            "name": gate.name,
            "id": gate.id,
            "tick": self.hits[k] if k < len(self.hits) else -1,
            "current": k == len(self.hits),
        });
    }
    return out;
}

impl AirRace.result(theirs: list[int]) -> str {
    mine = self.hits;
    gates = len(self.course);
    if len(mine) < gates {
        return f"Time up · {len(mine)}/{gates} gates";
    }
    verdict = "Won";
    if len(theirs) == gates {
        if mine[-1] == theirs[-1] {
            verdict = "Tie";
        } elif mine[-1] > theirs[-1] {
            verdict = "Second";
        }
    }
    return f"{verdict} · {round(mine[-1] / self.clock.hz, 2)} s";
}

impl AirRace.cockpit -> Perspective {
    b = self.ship;
    return Perspective(b.x, b.y, b.z, pitch=-0.045, fov=1.13);
}

impl thrust_frame(side: int, lift: int, thrust: int) -> int {
    return 13 + side + 3 * lift + 9 * thrust;
}

impl daylight(elapsed: float) -> Sun {
    return Sun(
        azimuth=0.42 + 0.26 * math.sin(elapsed * 0.07),
        elevation=0.195,
        power=8.0,
        green=0.67,
        blue=0.365,
        haze=0.0035,
        aerosol_depth=0.018,
        radius=82.0,
    );
}

impl AirRace.valid(frames: any) -> bool {
    return isinstance(frames, list)
        and len(frames) <= self.tape.capacity
        and all([
            isinstance(v, int) and not isinstance(v, bool) and 0 <= v < 27
            for v in frames
        ]);
}
