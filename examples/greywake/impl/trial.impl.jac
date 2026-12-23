impl Trial.start {
    self.terrain();
    self.record();
}

impl Trial.terrain {
    (x, y, z) = self.solver.position(False);
    (u, v, w) = self.solver.position(True);
    cx = cell_at(x);
    cz = cell_at(z);
    fx = cell_at(u);
    fz = cell_at(w);
    zone = [cx, cz, fx, fz];
    if zone == self.zone {
        return;
    }
    self.zone = zone;
    for pos in [[cx, cz], [fx, fz]] {
        for i in range(pos[0] - 1, pos[0] + 2) {
            for j in range(pos[1] - 1, pos[1] + 2) {
                if not self.solver.contains(i, j) {
                    heights = Vec[float].new();
                    for h in ground(i, j, FINE) {
                        heights.push(h);
                    }
                    self.solver.tile(i, j, FINE, SPAN, heights.as_slice());
                }
            }
        }
    }
    self.solver.retain(cx, cz, fx, fz);
}

impl Trial.lift(cargo: bool, hull: Hull) {
    (x, y, z) = self.solver.position(cargo);
    (a, b, c, d) = self.solver.orientation(cargo);
    (vx, vy, vz) = self.solver.velocity(cargo);
    (rx, ry, rz) = self.solver.spin(cargo);
    hull.sample(
        x, y, z, a, b, c, d, vy, rx, rz, self.solver.mass(cargo), (self.tick + 1) / 60
    );
    self.solver.reset(cargo);
    for (i, p) in enumerate(hull.points) {
        self.solver.lift(cargo, p.x, p.y, p.z, hull.forces[i]);
    }
}

impl Trial.sync {
    (x, y, z) = self.solver.position(False);
    (a, b, c, d) = self.solver.orientation(False);
    (vx, vy, vz) = self.solver.velocity(False);
    self.x = x;
    self.z = z;
    self.yaw = heading(a, b, c, d);
    self.speed = math.hypot(vx, vz);
}

impl Trial.input(packed: int) {
    if self.won {
        return;
    }
    motor = throttle(packed);
    self.terrain();
    self.lift(False, self.launch);
    self.lift(True, self.cargo);
    (vx, vy, vz) = self.solver.velocity(False);
    (rx, ry, rz) = self.solver.spin(False);
    self.launch.drive(
        packed - 3 * motor, motor, self.yaw, vx, vz, ry, self.solver.mass(False)
    );
    self.solver.drive(self.launch.thrust_x, self.launch.thrust_z, self.launch.torque);
    self.solver.advance();
    key = self.solver.contact();
    while key >= 0 {
        other = ["launch", "freight", "cape", "west", "east", "rim"][key];
        self.contacts.append(Impact(self.tick + 1, other, self.speed));
        key = self.solver.contact();
    }
    self.sync();
    self.advance();
    if self.tick % 300 == 0 and self.tick == len(self.saves) * 300 {
        self.record();
    }
}

impl Trial.record {
    self.solver.record(len(self.saves));
    self.saves.append(Save(self.tick, self.hits[:], self.contacts[:]));
}

impl Trial.fork {
    self.saves = [save for save in self.saves if save.tick <= self.tick];
    self.solver.fork(len(self.saves));
}

impl Trial.seek(tick: int, past: list[int]) {
    goal = max(0, min(tick, len(past)));
    index = min(len(self.saves) - 1, goal // 300);
    saved = self.saves[index];
    self.solver.restore(index);
    self.zone = [];
    self.rewind(saved.tick, saved.hits);
    self.contacts = saved.contacts[:];
    self.sync();
    for i in range(saved.tick, goal) {
        self.input(past[i]);
    }
}
