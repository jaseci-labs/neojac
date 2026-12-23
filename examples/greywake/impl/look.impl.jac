impl Point.move(x: float, y: float, z: float) {
    self.x = x;
    self.y = y;
    self.z = z;
}

impl Point.xyz -> list[float] {
    return [self.x, self.y, self.z];
}

impl Lens.home {
    self.aim.move(3.0, 3.0, -8.0);
    self.radius = 38.0;
    self.pitch = 0.12;
    self.azimuth = -0.12;
    self.view = "Orbit";
}

impl Lens.pose -> dict[str, any] {
    return {
        "mode": self.view,
        "center": self.aim.xyz(),
        "distance": self.radius,
        "pitch": self.pitch,
        "azimuth": self.azimuth,
    };
}

impl Lens.track(trip: Course, aspect: float) {
    if not aspect > 0.0 {
        raise ValueError("expected positive camera aspect");
    }
    if self.view == "Player" {
        sx = math.sin(trip.yaw);
        cz = math.cos(trip.yaw);
        self.eye.move(trip.x - 6 * sx, 3.4, trip.z + 6 * cz);
        self.subject.move(trip.x + 4 * sx, 0.55, trip.z - 4 * cz);
    } elif self.view == "Dolly" {
        a = math.pi * 2 * ((self.ticks % 960) / 960);
        reach = 25 + 13 * math.cos(a);
        self.eye.move(
            14 - reach * math.sin(a), 8 + 3 * math.sin(a), -13 + reach * math.cos(a)
        );
        self.subject.move(14.0, 5.0, -13.0);
    } elif self.view == "Map" {
        self.eye.move(0.0, 87.0, 0.001);
        self.subject.move(0.0, 0.0, 0.0);
    } else {
        r = self.radius * math.cos(self.pitch);
        self.eye.move(
            self.aim.x + r * math.sin(self.azimuth),
            self.aim.y + self.radius * math.sin(self.pitch),
            self.aim.z + r * math.cos(self.azimuth),
        );
        self.subject.move(self.aim.x, self.aim.y, self.aim.z);
    }
    dx = self.subject.x - self.eye.x;
    dy = self.subject.y - self.eye.y;
    dz = self.eye.z - self.subject.z;
    flat = math.hypot(dx, dz);
    distance = math.hypot(flat, dy);
    self.cy = dz / flat if flat else 1.0;
    self.sy = dx / flat if flat else 0.0;
    self.cp = flat / distance;
    self.sp = dy / distance;
    self.fy = 1 / math.tan(math.pi * 22 / 180);
    self.fx = self.fy / aspect;
}

impl Lens.fly(ahead: float, side: float) {
    self.aim.x += self.sy * self.cp * ahead + self.cy * side;
    self.aim.y += self.sp * ahead;
    self.aim.z += -self.cy * self.cp * ahead + self.sy * side;
}

impl Lens.ray(x: float, y: float) -> Point {
    across = x / self.fx;
    high = y / self.fy;
    along = self.cp - high * self.sp;
    length = math.sqrt(1 + across * across + high * high);
    return Point(
        (self.sy * along + self.cy * across) / length,
        (self.sp + self.cp * high) / length,
        (-self.cy * along + self.sy * across) / length,
    );
}

impl Lens.projection -> dict[str, float] {
    return {
        "eye_x": self.eye.x,
        "eye_y": self.eye.y,
        "eye_z": self.eye.z,
        "cy": self.cy,
        "sy": self.sy,
        "cp": self.cp,
        "sp": self.sp,
        "fx": self.fx,
        "fy": self.fy,
        "seconds": self.ticks / 60,
    };
}
