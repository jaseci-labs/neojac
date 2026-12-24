comptime HULL: tuple[float, float, float] = (0.61, 0.24, 1.19),
         CRATE: tuple[float, float, float] = (0.54, 0.54, 0.54);

impl displaced(half: Vector) -> float {
    return 8 * half[0] * half[1] * half[2] * DENSITY;
}

impl tile(x: int, z: int) -> Shape {
    key = cell_id(x, z);
    if key not in TILES {
        points = ground(x, z, FINE);
        side = FINE + 1;
        TILES[key] = Shape.heights(
            [points[i * side + j] for j in range(side) for i in range(side)],
            float(SPAN),
            float(SPAN),
        );
    }
    return TILES[key];
}

impl Trial.postinit {
    self.hull = self.moored("launch", HULL, 21.0, 0.0);
    self.freight = self.moored("freight", CRATE, 9.0, 0.8);
    self.fixed("cape", Shape.cylinder(4.4, 2.0), 14.0, -13.0);
    self.fixed("west", Shape.box((1.0, 3.0, 32.0)), -33.0, 0.0);
    self.fixed("east", Shape.box((1.0, 3.0, 32.0)), 33.0, 0.0);
    for x in range(-REACH, REACH + 1) {
        for z in range(-REACH, REACH + 1) {
            self.fixed("rim", tile(x, z), float(x * SPAN), float(z * SPAN));
        }
    }
    self.record();
}

impl Trial.moored(id: str, half: Vector, z: float, drag: float) -> int {
    key = self.space.add(
        Shape.box(half),
        Transform(z=z),
        mass=displaced(half),
        friction=0.35,
        restitution=0.12,
        continuous=True,
        damping=(drag, 1.8),
        sleeps=False,
        watch=id == "launch",
    );
    self.names[key] = id;
    return key;
}

impl Trial.fixed(id: str, shape: Shape, x: float, z: float) {
    key = self.space.add(shape, Transform(x, 0.0, z), friction=0.35, restitution=0.12);
    self.names[key] = id;
}

impl Trial.boat -> Motion {
    return self.space.state(self.hull);
}

impl Trial.load -> Motion {
    return self.space.state(self.freight);
}

impl Trial.lift(key: int, hull: Hull, half: Vector) -> Motion {
    now = self.space.state(key);
    p = now.pose;
    q = p.rotation;
    hull.sample(
        p.x,
        p.y,
        p.z,
        q[0],
        q[1],
        q[2],
        q[3],
        now.velocity[1],
        now.spin[0],
        now.spin[2],
        displaced(half),
        (self.tick + 1) * STEP,
    );
    for (i, at) in enumerate(hull.points) {
        self.space.force(key, (0.0, hull.forces[i], 0.0), (at.x, at.y, at.z));
    }
    return now;
}

impl Trial.sync {
    now = self.boat();
    q = now.pose.rotation;
    self.x = now.pose.x;
    self.z = now.pose.z;
    self.yaw = heading(q[0], q[1], q[2], q[3]);
    self.speed = math.hypot(now.velocity[0], now.velocity[2]);
}

impl Trial.input(packed: int) {
    if self.won {
        return;
    }
    motor = throttle(packed);
    now = self.lift(self.hull, self.launch, HULL);
    self.lift(self.freight, self.cargo, CRATE);
    self.launch.drive(
        packed - 3 * motor,
        motor,
        self.yaw,
        now.velocity[0],
        now.velocity[2],
        now.spin[1],
        displaced(HULL),
    );
    self.space.force(self.hull, (self.launch.thrust_x, 0.0, self.launch.thrust_z));
    self.space.torque(self.hull, (0.0, self.launch.torque, 0.0));
    self.space.tick(STEP);
    for touch in self.space.contacts() {
        if touch.began {
            self.contacts.append(
                Impact(self.tick + 1, self.names[touch.other(self.hull)], self.speed)
            );
        }
    }
    self.sync();
    self.advance();
    if self.tick % 300 == 0 and self.tick == len(self.saves) * 300 {
        self.record();
    }
}

impl Trial.record {
    self.saves.append(
        Save(self.tick, self.hits[:], self.contacts[:], self.space.save())
    );
}

impl Trial.fork {
    self.saves = [save for save in self.saves if save.tick <= self.tick];
}

impl Trial.seek(tick: int, past: list[int]) {
    goal = max(0, min(tick, len(past)));
    saved = self.saves[min(len(self.saves) - 1, goal // 300)];
    self.space.restore(saved.state);
    self.rewind(saved.tick, saved.hits);
    self.contacts = saved.contacts[:];
    self.sync();
    for i in range(saved.tick, goal) {
        self.input(past[i]);
    }
}

impl Trial.lines(limit: int) -> list[float] {
    out: list[float] = [];
    shapes: list[tuple[Shape, Transform]] = [
        (Shape.box(HULL), self.boat().pose),
        (Shape.box(CRATE), self.load().pose),
        (Shape.cylinder(4.4, 2.0), Transform(14.0, 0.0, -13.0)),
        (Shape.box((1.0, 3.0, 32.0)), Transform(-33.0)),
        (Shape.box((1.0, 3.0, 32.0)), Transform(33.0)),
    ];
    cx = cell_at(self.x);
    cz = cell_at(self.z);
    for x in range(max(-REACH, cx - 1), min(REACH, cx + 1) + 1) {
        for z in range(max(-REACH, cz - 1), min(REACH, cz + 1) + 1) {
            shapes.append((tile(x, z), Transform(x * SPAN, 0.0, z * SPAN)));
        }
    }
    for (shape, pose) in shapes {
        m = pose.matrix();
        faces = shape.faces();
        for start in range(0, len(faces), 9) {
            corners = [
                (
                    m[0] * x + m[1] * y + m[2] * z + m[3],
                    m[4] * x + m[5] * y + m[6] * z + m[7],
                    m[8] * x + m[9] * y + m[10] * z + m[11],
                )
                for (x, y, z) in [
                    (faces[start + k], faces[start + k + 1], faces[start + k + 2])
                    for k in [0, 3, 6]
                ]
            ];
            for (a, b) in [(0, 1), (1, 2), (2, 0)] {
                out.extend([*corners[a], *corners[b]]);
            }
            if len(out) > limit - 18 {
                return out;
            }
        }
    }
    return out;
}
