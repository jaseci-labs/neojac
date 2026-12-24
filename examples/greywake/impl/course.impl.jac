impl throttle(packed: int) -> int {
    if packed < -4 or packed > 4 {
        raise ValueError("harbor controls must be between -4 and 4");
    }
    return (packed + 1) // 3;
}

impl Course.pilot -> int {
    if self.won {
        return 0;
    }
    point = self.route[self.lit];
    diff = math.atan2(point.x - self.x, self.z - point.z) - self.yaw;
    turn = math.atan2(math.sin(diff), math.cos(diff));
    return (1 if turn > 0.03 else (-1 if turn < -0.03 else 0))
        + (3 if abs(turn) < 0.45 else 0);
}

impl Course.target -> str {
    return "Docked" if self.won else self.route[self.lit].name;
}

impl Course.advance {
    if self.won {
        return;
    }
    self.tick += 1;
    point = self.route[self.lit];
    if math.hypot(self.x - point.x, self.z - point.z) < 2.1 {
        self.hits.append(self.tick);
        self.lit += 1;
        self.won = self.lit == len(self.route);
    }
}

impl Course.rewind(tick: int, hits: list[int]) {
    self.tick = tick;
    self.hits = hits[:];
    self.lit = len(hits);
    self.won = self.lit == len(self.route);
}
