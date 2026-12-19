impl Voyage.step(steer: int, motor: int) {
    if self.won {
        return;
    }
    self.tick += 1;
    self.yaw += steer * 0.032;
    self.speed += (motor * 6.0 - self.speed) * 0.045;
    dx = self.x + Math.sin(self.yaw) * self.speed / 60;
    dz = self.z - Math.cos(self.yaw) * self.speed / 60;
    if abs(dx) <= 32 and abs(dz) <= 30 and Math.hypot(dx - 14, dz + 13) > 4.5 {
        self.x = dx;
        self.z = dz;
    } else {
        self.speed = 0.0;
    }
    point = self.route[self.lit];
    if Math.hypot(self.x - point.x, self.z - point.z) < 2.1 {
        self.hits.append(self.tick);
        self.lit += 1;
        self.won = self.lit == len(self.route);
    }
}

impl Voyage.target -> str {
    return "Docked" if self.won else self.route[self.lit].name;
}
