impl Voyage.sync {
    pos: any = self.basin.hull.translation();
    v: any = self.basin.hull.linvel();
    self.x = pos.x;
    self.z = pos.z;
    self.yaw = self.basin.heading();
    self.speed = Math.hypot(v.x, v.z);
}

impl Voyage.record {
    self.saves.append(
        Checkpoint(
            tick=self.tick,
            data=self.basin.space.takeSnapshot(),
            tiles=self.basin.tiles.copy(),
            hits=self.hits[:],
            contacts=self.basin.contacts[:],
        ),
    );
}

impl Voyage.fork {
    self.saves = [save for save in self.saves if save.tick <= self.tick];
}

impl Voyage.seek(tick: int, past: list[int]) {
    goal = max(0, min(tick, len(past)));
    index = min(len(self.saves) - 1, goal // 300);
    saved = self.saves[index];
    self.basin.restore(saved.data, saved.tiles);
    self.rewind(saved.tick, saved.hits);
    self.basin.contacts = saved.contacts[:];
    self.sync();
    for i in range(saved.tick, goal) {
        self.input(past[i]);
    }
}

impl Voyage.input(packed: int) {
    motor = throttle(packed);
    self.step(packed - 3 * motor, motor);
}

impl Voyage.step(steer: int, motor: int) {
    if self.won {
        return;
    }
    self.basin.sail(steer, motor, self.tick + 1);
    self.sync();
    self.advance();
    if self.tick % 300 == 0 and self.tick == len(self.saves) * 300 {
        self.record();
    }
}
