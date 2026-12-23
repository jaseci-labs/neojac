impl Basin.open {
    r: any = self.engine;
    self.space = new(r.World, {"x": 0, "y": -9.81, "z": 0});
    self.space.timestep = 1 / 60;
    self.queue = new(r.EventQueue, True);
    self.shapes = new(Map);
    c: any = r["ColliderDesc"];
    self.hull = self.body("launch", 0, 0, 21, c.cuboid(0.61, 0.24, 1.19), True);
    self.freight = self.body("freight", 0, 0, 9, c.cuboid(0.54, 0.54, 0.54), True);
    self.body("cape", 14, 0, -13, c.cylinder(2, 4.4), False);
    for direction in [-1, 1] {
        self.body(
            "west" if direction < 0 else "east",
            direction * 33,
            0,
            0,
            c.cuboid(1, 3, 32),
            False,
        );
    }
    self.terrain();
}

impl Basin.body(
    id: str, x: float, y: float, z: float, shape: any, mobile: bool
) -> any {
    r: any = self.engine;
    desc: any = r["RigidBodyDesc"].dynamic() if mobile else r["RigidBodyDesc"].fixed();
    desc.setTranslation(x, y, z);
    if mobile {
        desc.setCcdEnabled(True).setCanSleep(False).setAngularDamping(1.8);
        if id == "launch" {
            shape.setActiveEvents(r.ActiveEvents.COLLISION_EVENTS);
        } else {
            desc.setLinearDamping(0.8);
        }
    }
    body: any = self.space.createRigidBody(desc);
    collider: any = self.space.createCollider(
        shape.setDensity(450).setRestitution(0.12).setFriction(0.35), body
    );
    self.shapes.set(collider.handle, id);
    return body;
}

impl Basin.close {
    self.queue.free();
    self.space.free();
}

impl Basin.restore(data: any, tiles: dict[str, float]) {
    self.tiles = tiles.copy();
    self.zone = "";
    next_space: any = self.engine["World"].restoreSnapshot(data);
    hull: any = next_space.getRigidBody(self.hull.handle);
    freight: any = next_space.getRigidBody(self.freight.handle);
    self.space.free();
    self.space = next_space;
    self.hull = hull;
    self.freight = freight;
    self.queue.clear();
}

impl Basin.lift(body: any, hull: Hull, seconds: float) {
    p: any = body.translation();
    q: any = body.rotation();
    v: any = body.linvel();
    omega: any = body.angvel();
    hull.sample(
        p.x, p.y, p.z, q.x, q.y, q.z, q.w, v.y, omega.x, omega.z, body.mass(), seconds
    );
    body.resetForces(True);
    body.resetTorques(True);
    for i in range(len(hull.points)) {
        point = hull.points[i];
        body.addForceAtPoint(
            {"x": 0, "y": hull.forces[i], "z": 0},
            {"x": point.x, "y": point.y, "z": point.z},
            True,
        );
    }
}

impl Basin.heading -> float {
    q: any = self.hull.rotation();
    return heading(q.x, q.y, q.z, q.w);
}

impl Basin.sail(turn: int, power: int, tick: int) {
    self.terrain();
    self.lift(self.hull, self.launch, tick / 60);
    self.lift(self.freight, self.cargo, tick / 60);
    v: any = self.hull.linvel();
    rate: any = self.hull.angvel();
    self.launch.drive(turn, power, self.heading(), v.x, v.z, rate.y, self.hull.mass());
    self.hull.addForce(
        {"x": self.launch.thrust_x, "y": 0, "z": self.launch.thrust_z}, True
    );
    self.hull.addTorque({"x": 0, "y": self.launch.torque, "z": 0}, True);
    self.space.step(self.queue);
    self.queue.drainCollisionEvents(
        lambda (a: float, b: float, began: bool) {
            self.hit(a, b, began, tick, Math.hypot(v.x, v.z));
        },
    );
}

impl Basin.hit(a: float, b: float, started: bool, tick: int, speed: float) {
    if started {
        handle = b if self.shapes.get(a) == "launch" else a;
        other: str = self.shapes.get(handle) if self.shapes.has(handle) else "rim";
        self.contacts.append(Contact(tick=tick, other=other, speed=speed));
    }
}

impl Basin.inspect -> any {
    return {
        "bodies": self.space.bodies.len(),
        "colliders": self.space.colliders.len(),
        "tiles": len(self.tiles),
        "contacts": [
            {"tick": contact.tick, "id": contact.other, "speed": contact.speed}
            for contact in self.contacts
        ],
    };
}

impl Basin.terrain {
    hull: any = self.hull.translation();
    cargo: any = self.freight.translation();
    cx = cell_at(hull.x);
    cz = cell_at(hull.z);
    fx = cell_at(cargo.x);
    fz = cell_at(cargo.z);
    zone = cell_id(cx, cz) + ":" + cell_id(fx, fz);
    if zone == self.zone {
        return;
    }
    self.zone = zone;
    next_map: dict[str, float] = {};
    for pos in [[cx, cz], [fx, fz]] {
        for x in range(pos[0] - 1, pos[0] + 2) {
            for z in range(pos[1] - 1, pos[1] + 2) {
                key = cell_id(x, z);
                if key in next_map {
                    continue;
                }
                if key in self.tiles {
                    next_map[key] = self.tiles[key];
                } else {
                    data: any = new(window.Float32Array, ground(x, z, FINE));
                    shape: any = self.engine["ColliderDesc"].heightfield(
                        FINE, FINE, data, {"x": SPAN, "y": 1, "z": SPAN}
                    );
                    shape.setTranslation(x * SPAN, 0, z * SPAN);
                    tile: any = self.space.createCollider(shape);
                    next_map[key] = tile.handle;
                }
            }
        }
    }
    for (id, handle) in self.tiles.items() {
        if id not in next_map {
            self.space.removeCollider(self.space.getCollider(handle), False);
        }
    }
    self.tiles = next_map;
}
