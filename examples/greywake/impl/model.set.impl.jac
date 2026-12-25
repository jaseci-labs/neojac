impl Models.add(
    id: str,
    name: str,
    kind: str,
    region: str,
    behavior: str,
    x: float,
    y: float,
    z: float,
    group: str = "",
) -> Part {
    item = Part(
        id, name, kind, region, behavior, Point(x, y, z), len(self.parts), group or id
    );
    self.parts.append(item);
    self.by_id[id] = item;
    return item;
}

impl Models.create(trip: Course) {
    self.headland();
    self.woods();
    for (i, gate) in enumerate(trip.route) {
        dock = i == len(trip.route) - 1;
        buoy = self.add(
            f"mark{i}",
            gate.name,
            "Dock" if dock else "Buoy",
            "Channel",
            "Enter the marked circle in order to advance.",
            gate.x,
            0.0,
            gate.z,
        );
        if dock {
            for k in range(12) {
                buoy.box(k * 0.27, 0.32, -1.6, 0.25, 0.16, 1.8, 0x874527);
            }
        } else {
            buoy.taper(0.0, 0.45, 0.0, 0.28, 0.13, 0.95, 10, 0xce4228);
        }
        buoy.globe(0.0, 1.03, 0.0, 0.17, 0.17, 0.17, 5, 0xffb947, 1.0);
        self.add(
            f"ring{i}", gate.name, "Target", "Channel", "", gate.x, 0.0, gate.z, buoy.id
        ).ring();
    }
    crate = self.add(
        "freight",
        "Drifting cargo",
        "Rigid body",
        "Channel",
        "The floating crate drifts under wave and contact forces. Sail into it to test "
        "collisions.",
        0.0,
        0.0,
        9.0,
    );
    crate.box(0.0, 0.0, 0.0, 1.08, 1.08, 1.08, 0xa85426);
    for side in [-0.36, 0.36] {
        crate.box(0.0, 0.0, side, 1.1, 1.1, 0.09, 0x302f38);
        crate.box(side, 0.0, 0.0, 0.09, 1.11, 1.11, 0x322d2f);
    }
    self.boat(
        self.add(
            "launch",
            "Pilot launch",
            "Player",
            "Channel",
            "Throttle and steering move the launch. Reach the buoys in order, then "
            "dock.",
            trip.x,
            0.0,
            trip.z,
        ),
    );
    self.bird();
    beam = self.add(
        "beam", "Light shaft", "Light", "Headland", "", 14.0, 9.7, -13.0, "light"
    );
    beam.cone();
    beam.alpha = 0.045;
    for (lane, color) in enumerate([0x75c8ff, 0x75f5cb, 0xffc064, 0xe694ff]) {
        rival = self.add(
            f"rival{lane}",
            f"Lane {lane + 1}",
            "Opponent",
            "Channel",
            "Race ghost",
            0.0,
            0.0,
            21.0,
        );
        rival.alpha = 0.6;
        rival.tint = color;
        rival.active = False;
        self.boat(rival);
    }
    for item in self.parts {
        item.first = self.count;
        self.count += len(item.vertices) // 4;
    }
    self.opaque = beam.first;
    self.beam = len(beam.vertices) // 4;
    self.draw(trip, 0.0, "");
}

impl Models.headland {
    island = self.add(
        "cape",
        "North head",
        "Terrain",
        "Headland",
        "The rock shelf stops the launch.",
        14.0,
        0.0,
        -13.0,
    );
    for i in range(15) {
        a = i * 2.4;
        r = 2.8 if i > 0 else 0.0;
        island.globe(
            math.cos(a) * r,
            0.0,
            math.sin(a) * r,
            2.016,
            1.98 + 0.504 * math.sin(i),
            1.8,
            3,
            0x424451 if i % 2 else 0x363e50,
        );
    }
    tower = self.add(
        "light",
        "Beacon",
        "Lighthouse",
        "Headland",
        "The rotating lens marks the harbor entrance.",
        14.0,
        1.5,
        -13.0,
    );
    for i in range(4) {
        tower.taper(
            0.0,
            0.9 + 1.8 * i,
            0.0,
            1.36 - i * 0.12,
            1.24 - i * 0.12,
            1.8,
            16,
            0xf4dab4 if i % 2 == 0 else 0xb4372c,
        );
    }
    tower.taper(0.0, 7.3, 0.0, 1.18, 1.42, 0.35, 16, 0x253341);
    tower.taper(0.0, 8.2, 0.0, 0.85, 0.85, 1.5, 12, 0xffd082, 1.0, 1.0);
    for i in range(8) {
        tower.box(
            0.88 * math.sin(i * math.pi / 4),
            8.2,
            0.88 * math.cos(i * math.pi / 4),
            0.075,
            1.55,
            0.075,
            0x252643,
        );
    }
    tower.taper(0.0, 9.42, 0.0, 1.38, 0.0, 1.0, 12, 0x293949);
    tower.taper(0.0, 10.29, 0.0, 0.04, 0.025, 1.1, 6, 0x151f30);
    lodge = self.add(
        "cabin",
        "Keeper’s lodge",
        "Building",
        "Headland",
        "A landmark on the east side of the dock.",
        16.4,
        2.0,
        -12.0,
    );
    lodge.box(0.0, 0.55, 0.0, 2.4, 1.8, 2.5, 0xe19760);
    for sign in [-1, 1] {
        lodge.tri(
            Point(-1.52 * sign, 1.355, 1.52 * sign),
            Point(1.52 * sign, 1.355, 1.52 * sign),
            Point(0.0, 2.805, 0.0),
            0x572d35,
        );
        lodge.tri(
            Point(1.52 * sign, 1.355, 1.52 * sign),
            Point(1.52 * sign, 1.355, -1.52 * sign),
            Point(0.0, 2.805, 0.0),
            0x572d35,
        );
        lodge.box(0.62 * sign, 0.57, 1.26, 0.42, 0.63, 0.04, 0xffd98d, 1.0);
    }
}

impl Models.woods {
    for sign in [-1, 1] {
        bank = self.add(
            "west" if sign < 0 else "east",
            "West pines" if sign < 0 else "East pines",
            "Forest",
            "Horizon",
            "Coastal pines outside the navigation boundary.",
            sign * 39.0,
            0.0,
            0.0,
        );
        for i in range(12) {
            h = 3.4 + 1.5 * math.sin(i * 2.48);
            z = i * 6.0 - 34;
            bank.globe(0.0, 0.0, z, 7.0, h, 8.0, 3, 0x374855);
            for k in range(30) {
                n = i * 30 + k;
                height = 2.8 + 1.9 * math.sin(431 * n);
                bank.taper(
                    math.cos(n * 13.1) * 4.2,
                    h * 0.63 + height * 0.45,
                    z + math.sin(n * 43.1) * 3,
                    0.7,
                    0.0,
                    height,
                    7,
                    0x14373a,
                );
            }
        }
    }
}

impl Models.boat(part: Part) {
    part.taper(0.0, 0.17, 0.0, 0.44, 0.7, 0.42, 7, 0xb93820, 1.95);
    part.box(0.0, 0.57, 0.17, 0.92, 0.5, 1.05, 0xfff2d8);
    part.box(0.0, 0.91, 0.17, 0.84, 0.26, 0.98, 0x243f53);
    part.box(0.0, 1.1, 0.17, 1.02, 0.11, 1.24, 0xfff3ca);
    part.taper(0.0, 1.47, 0.21, 0.035, 0.018, 0.67, 8, 0x223247);
}

impl Models.bird {
    bird = self.add(
        "gull",
        "Herring gull",
        "Skeletal mesh",
        "Channel",
        "A four-joint wing cycle alternates with a glide over the channel.",
        0.0,
        0.0,
        0.0,
    );
    bird.globe(0.0, 0.0, 0.0, 0.104, 0.108, 0.343, 6, 0xf5efe4);
    bird.globe(0.0, 0.082, -0.285, 0.092, 0.092, 0.092, 5, 0xfff7e9);
    bird.globe(0.0, 0.069, -0.417, 0.032, 0.032, 0.068, 3, 0xffb943);
    bird.globe(0.0, 0.0, 0.33, 0.14, 0.02, 0.145, 3, 0xebeced);
    for side in [-1, 1] {
        bird.globe(0.084 * side, 0.098, -0.306, 0.016, 0.016, 0.016, 3, 0x162032);
    }
    self.add("wings", "Wingbeat", "Rig", "Channel", "", 0.0, 0.0, 0.0, bird.id);
    self.flap(0.0);
}

impl Models.flap(seconds: float) {
    a = seconds * math.pi / 8;
    bird = self.by_id["gull"];
    bird.position.move(
        4 + 8 * math.cos(a), 6 + 0.55 * math.sin(2 * a), -4 + 8 * math.sin(a)
    );
    bird.spin(math.pi - a, -0.19);
    wings = self.by_id["wings"];
    wings.position = bird.position;
    wings.basis = bird.basis;
    wings.rotation = bird.rotation;
    wings.vertices = [];
    wings.normals = [];
    wings.colors = [];
    phase = min((seconds % 2.0) / 0.15, 8.0);
    key = int(phase) % 4;
    blend = phase - int(phase);
    arms = [0.22, 0.64, 0.05, -0.46, 0.22];
    wrists = [-0.32, -0.61, -0.07, 0.18, -0.32];
    self.arm = arms[key] * (1 - blend) + arms[key + 1] * blend;
    self.wrist = wrists[key] * (1 - blend) + wrists[key + 1] * blend;
    for side in [-1, 1] {
        points: list[Point] = [];
        for (k, x) in enumerate([0.03, 0.28, 0.42, 0.56, 0.93]) {
            weight = [0.0, 0.0, 0.45, 1.0, 1.0][k];
            y = 0.06 - 0.33 * abs(x - 0.42);
            dx = x - 0.42;
            px = x
                + weight * (dx * (math.cos(self.wrist) - 1) - y * math.sin(self.wrist));
            py = y
                + weight * (dx * math.sin(self.wrist) + y * (math.cos(self.wrist) - 1));
            for rib in [-1, 1] {
                z = [0.0, 0.03, -0.04, -0.02, 0.23][k]
                    + rib * [0.14, 0.12, 0.124, 0.1, 0.003][k];
                points.append(
                    Point(
                        side * (px * math.cos(self.arm) - py * math.sin(self.arm)),
                        px * math.sin(self.arm) + py * math.cos(self.arm),
                        z,
                    ),
                );
            }
            if k {
                j = 2 * k;
                l = j - 2 if side > 0 else j;
                r = j if side > 0 else j - 2;
                wings.quad(
                    points[l], points[l + 1], points[r + 1], points[r], 0xccdae6
                );
            }
        }
    }
}

impl Models.draw(trip: Course, seconds: float, isolated: str) {
    self.flap(seconds);
    self.by_id["beam"].spin(seconds * math.pi / 8);
    for item in self.parts {
        item.visible = item.active and (not isolated or item.group == isolated);
    }
    for i in range(len(trip.route)) {
        ring = self.by_id[f"ring{i}"];
        ring.visible = ring.visible and i <= trip.lit;
        ring.tint = 0x60e6b4 if i < trip.lit else 0xffbd45;
    }
}

impl Models.matrices -> list[float] {
    rows = [item.matrix() for item in self.parts];
    values: list[float] = [];
    for j in range(0, 16, 4) {
        for row in rows {
            values.extend(row[j:j + 4]);
        }
    }
    return values;
}

impl Models.pick(eye: Point, ray: Point) -> tuple[str, float] {
    nearest = 700.0;
    id = "";
    for item in self.parts {
        if item.visible and item.id != "beam" and item.kind != "Opponent" {
            t = item.hit(eye, ray, nearest);
            if t < nearest {
                id = item.group;
                nearest = t;
            }
        }
    }
    return (id, nearest);
}

impl Models.bounds(id: str) -> list[float] {
    bounds: list[float] = [];
    for item in self.parts {
        if item.group != id or item.id == "beam" {
            continue;
        }
        v = item.vertices;
        for j in range(0, len(v), 4) {
            p = item.transform(Point(v[j], v[j + 1], v[j + 2]));
            if not bounds {
                bounds = p.xyz() + p.xyz();
            }
            bounds[0] = min(bounds[0], p.x);
            bounds[1] = min(bounds[1], p.y);
            bounds[2] = min(bounds[2], p.z);
            bounds[3] = max(bounds[3], p.x);
            bounds[4] = max(bounds[4], p.y);
            bounds[5] = max(bounds[5], p.z);
        }
    }
    return bounds;
}
