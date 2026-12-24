impl Part.orient(x: float, y: float, z: float, w: float) {
    self.rotation = [x, y, z, w];
    self.basis = [
        1 - 2 * (y * y + z * z),
        2 * (x * y - z * w),
        2 * (x * z + y * w),
        2 * (x * y + z * w),
        1 - 2 * (x * x + z * z),
        2 * (y * z - x * w),
        2 * (x * z - y * w),
        2 * (y * z + x * w),
        1 - 2 * (x * x + y * y),
    ];
}

impl Part.spin(yaw: float, roll: float = 0.0) {
    sy = math.sin(yaw / 2);
    cy = math.cos(yaw / 2);
    sr = math.sin(roll / 2);
    cr = math.cos(roll / 2);
    self.orient(sy * sr, sy * cr, cy * sr, cy * cr);
}

impl Part.transform(p: Point) -> Point {
    m = self.basis;
    v = self.position;
    return Point(
        p.x * m[0] + p.y * m[1] + p.z * m[2] + v.x,
        p.x * m[3] + p.y * m[4] + p.z * m[5] + v.y,
        p.x * m[6] + p.y * m[7] + p.z * m[8] + v.z,
    );
}

impl Part.local(p: Point, origin: bool) -> Point {
    m = self.basis;
    x = p.x - self.position.x if origin else p.x;
    y = p.y - self.position.y if origin else p.y;
    z = p.z - self.position.z if origin else p.z;
    return Point(
        m[0] * x + m[3] * y + m[6] * z,
        m[1] * x + m[4] * y + m[7] * z,
        m[2] * x + m[5] * y + m[8] * z,
    );
}

impl Part.matrix -> list[float] {
    m = self.basis;
    p = self.position;
    return [
        m[0],
        m[1],
        m[2],
        p.x,
        m[3],
        m[4],
        m[5],
        p.y,
        m[6],
        m[7],
        m[8],
        p.z,
        ((self.tint >> 16) & 255) / 255 if self.tint >= 0 else -1.0,
        ((self.tint >> 8) & 255) / 255,
        (self.tint & 255) / 255,
        self.alpha if self.visible else 0.0,
    ];
}

impl Part.hit(eye: Point, ray: Point, nearest: float) -> float {
    o = self.local(eye, True);
    d = self.local(ray, False);
    return trace(self.vertices, [], o, d, nearest);
}

impl trace(
    v: list[float], faces: list[int], o: Point, d: Point, nearest: float
) -> float {
    for k in range(0, len(faces) if faces else len(v) // 4, 3) {
        j = 4 * faces[k] if faces else 4 * k;
        p = 4 * faces[k + 1] if faces else j + 4;
        q = 4 * faces[k + 2] if faces else j + 8;
        ax = v[p] - v[j];
        ay = v[p + 1] - v[j + 1];
        az = v[p + 2] - v[j + 2];
        bx = v[q] - v[j];
        edge_y = v[q + 1] - v[j + 1];
        bz = v[q + 2] - v[j + 2];
        px = d.y * bz - d.z * edge_y;
        py = d.z * bx - d.x * bz;
        pz = d.x * edge_y - d.y * bx;
        det = ax * px + ay * py + az * pz;
        if abs(det) < 1e-10 {
            continue;
        }
        tx = o.x - v[j];
        ty = o.y - v[j + 1];
        tz = o.z - v[j + 2];
        u = (tx * px + ty * py + tz * pz) / det;
        if u < 0 or u > 1 {
            continue;
        }
        qx = ty * az - tz * ay;
        qy = tz * ax - tx * az;
        qz = tx * ay - ty * ax;
        w = (d.x * qx + d.y * qy + d.z * qz) / det;
        if w < 0 or w + u > 1 {
            continue;
        }
        t = (bx * qx + edge_y * qy + bz * qz) / det;
        if 0.12 <= t < nearest {
            nearest = t;
        }
    }
    return nearest;
}

impl Part.tri(a: Point, b: Point, c: Point, color: int, glow: float = 0.0) {
    x = (b.y - a.y) * (c.z - a.z) - (b.z - a.z) * (c.y - a.y);
    y = (b.z - a.z) * (c.x - a.x) - (b.x - a.x) * (c.z - a.z);
    z = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
    length = math.sqrt(x * x + y * y + z * z);
    if length <= 1e-12 {
        raise ValueError(f"degenerate triangle in {self.id}");
    }
    label = f"#{color:06x}";
    if label not in self.palette {
        self.palette.append(label);
    }
    for v in [a, b, c] {
        self.vertices.extend([v.x, v.y, v.z, float(self.index)]);
        self.normals.extend([x / length, y / length, z / length, glow]);
        self.colors.extend([
            ((color >> 16) & 255) / 255,
            ((color >> 8) & 255) / 255,
            (color & 255) / 255,
            1.0,
        ]);
    }
}

impl Part.quad(a: Point, b: Point, c: Point, d: Point, color: int, glow: float = 0.0) {
    self.tri(a, b, c, color, glow);
    self.tri(a, c, d, color, glow);
}

impl Part.box(
    x: float,
    y: float,
    z: float,
    width: float,
    height: float,
    depth: float,
    color: int,
    glow: float = 0.0,
) {
    corners = [
        Point(x + a * width, y + b * height, z + c * depth)
        for a in [-0.5, 0.5]
        for b in [-0.5, 0.5]
        for c in [-0.5, 0.5]
    ];
    for face in [
        [0, 1, 3, 2],
        [4, 6, 7, 5],
        [0, 4, 5, 1],
        [2, 3, 7, 6],
        [0, 2, 6, 4],
        [1, 5, 7, 3],
    ] {
        self.quad(
            corners[face[0]],
            corners[face[1]],
            corners[face[2]],
            corners[face[3]],
            color,
            glow,
        );
    }
}

impl Part.taper(
    x: float,
    y: float,
    z: float,
    bottom: float,
    top: float,
    height: float,
    sides: int,
    color: int,
    scale: float = 1.0,
    glow: float = 0.0,
) {
    lo = Point(x, y - height / 2, z);
    hi = Point(x, y + height / 2, z);
    for i in range(sides) {
        a = math.pi * 2 * i / sides;
        b = math.pi * 2 * (i + 1) / sides;
        p = Point(x + bottom * math.cos(a), lo.y, z + scale * bottom * math.sin(a));
        q = Point(x + bottom * math.cos(b), lo.y, z + scale * bottom * math.sin(b));
        self.tri(lo, p, q, color, glow);
        if top > 0 {
            r = Point(x + top * math.cos(a), hi.y, z + scale * top * math.sin(a));
            s = Point(x + top * math.cos(b), hi.y, z + scale * top * math.sin(b));
            self.tri(hi, s, r, color, glow);
            self.quad(p, r, s, q, color, glow);
        } else {
            self.tri(p, hi, q, color, glow);
        }
    }
}

impl Part.globe(
    x: float,
    y: float,
    z: float,
    rx: float,
    ry: float,
    rz: float,
    steps: int,
    color: int,
    glow: float = 0.0,
) {
    last: list[Point] = [];
    for j in range(steps + 1) {
        lat = math.pi * (j / steps - 0.5);
        band: list[Point] = [];
        for i in range(2 * steps) {
            angle = math.pi * i / steps + (j % 2) * math.pi / (2 * steps);
            band.append(
                Point(
                    x + rx * math.cos(lat) * math.cos(angle),
                    y + ry * math.sin(lat),
                    z + rz * math.cos(lat) * math.sin(angle),
                ),
            );
        }
        if j {
            for i in range(2 * steps) {
                nxt = (i + 1) % (2 * steps);
                if j > 1 {
                    self.tri(last[i], band[i], last[nxt], color, glow);
                }
                if j < steps {
                    self.tri(last[nxt], band[i], band[nxt], color, glow);
                }
            }
        }
        last = band;
    }
}

impl Part.ring {
    for i in range(64) {
        a = i * math.pi / 32;
        b = (i + 1) * math.pi / 32;
        self.quad(
            Point(1.97 * math.cos(a), 0.19, 1.97 * math.sin(a)),
            Point(1.97 * math.cos(b), 0.19, 1.97 * math.sin(b)),
            Point(2.1 * math.cos(b), 0.19, 2.1 * math.sin(b)),
            Point(2.1 * math.cos(a), 0.19, 2.1 * math.sin(a)),
            0xffbd45,
            1.0,
        );
    }
}

impl Part.cone {
    for i in range(32) {
        a = i * math.pi / 16;
        b = (i + 1) * math.pi / 16;
        self.tri(
            Point(),
            Point(-36.0, 2.65 * math.cos(a), 2.65 * math.sin(a)),
            Point(-36.0, 2.65 * math.cos(b), 2.65 * math.sin(b)),
            0xffde92,
            1.0,
        );
    }
}
