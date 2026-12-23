impl Pontoon.place(
    x: float,
    y: float,
    z: float,
    qx: float,
    qy: float,
    qz: float,
    qw: float,
    vy: float,
    spin_x: float,
    spin_z: float,
) {
    a = self.lateral;
    b = self.longitudinal;
    dx = a * (1 - 2 * (qy * qy + qz * qz)) + 2 * b * (qx * qz + qw * qy);
    dy = 2 * (a * (qx * qy + qw * qz) + b * (qy * qz - qw * qx));
    dz = 2 * a * (qx * qz - qw * qy) + b * (1 - 2 * (qx * qx + qy * qy));
    self.x = x + dx;
    self.y = y + dy;
    self.z = z + dz;
    self.rate = vy + spin_z * dx - spin_x * dz;
}

impl Pontoon.immersion(surface: float, draft: float, travel: float) -> float {
    if travel <= 0.0 or draft < 0.0 {
        raise ValueError("expected positive travel and nonnegative draft");
    }
    return max(0.0, min(1.0, (surface - self.y + draft) / travel));
}

impl Pontoon.lift(
    surface: float,
    mass: float,
    gravity: float,
    draft: float,
    stiffness: float,
    damping: float,
    limit: float,
) -> float {
    if mass < 0.0
        or gravity < 0.0
        or draft < 0.0
        or stiffness < 0.0
        or damping < 0.0
        or limit < 0.0
    {
        raise ValueError("expected nonnegative buoyancy parameters");
    }
    depth = surface - self.y;
    if depth <= -draft {
        return 0.0;
    }
    return mass
        * max(0.0, min(limit, gravity + stiffness * depth - damping * self.rate));
}

impl heading(qx: float, qy: float, qz: float, qw: float) -> float {
    return -math.atan2(2 * (qw * qy + qx * qz), 1 - 2 * (qy * qy + qx * qx));
}

impl wave(x: float, z: float, seconds: float) -> float {
    return 0.06 * math.sin(-2 * z + seconds * 1.6 + x * 0.62)
        + 0.052 * math.cos(x * 1.34 + seconds);
}

impl Hull.init(half_width: float, half_length: float) {
    for a in [-half_width, half_width] {
        for b in [-half_length, half_length] {
            self.points.append(Pontoon(a, b));
            self.forces.append(0.0);
        }
    }
}

impl Hull.sample(
    x: float,
    y: float,
    z: float,
    qx: float,
    qy: float,
    qz: float,
    qw: float,
    vy: float,
    spin_x: float,
    spin_z: float,
    mass: float,
    seconds: float,
) {
    self.wet = 0.0;
    for i in range(len(self.points)) {
        p = self.points[i];
        p.place(x, y, z, qx, qy, qz, qw, vy, spin_x, spin_z);
        level = wave(p.x, p.z, seconds);
        self.wet += p.immersion(level, 0.24, 0.14) / 4;
        self.forces[i] = p.lift(level, mass / 4, 9.81, 0.25, 39.0, 6.0, 25.0);
    }
}

impl Hull.drive(
    turn: int, power: int, angle: float, vx: float, vz: float, spin: float, mass: float
) {
    self.thrust_x = (math.sin(angle) * power * 6 * self.wet - vx) * 5 * mass;
    self.thrust_z = (-math.cos(angle) * power * 6 * self.wet - vz) * 5 * mass;
    self.torque = (-2.15 * turn * self.wet - spin) * 9 * mass;
}
