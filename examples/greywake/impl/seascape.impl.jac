impl ease(t: f32) -> f32 {
    v = saturate(t);
    return v * v * (f32(3) - f32(2) * v);
}

impl dome(
    i: int,
    corners: tensor[f32, _, 2],
    clip: tensor[f32, _, 4],
    beam: tensor[f32, _, 3],
    cy: f32,
    sy: f32,
    cp: f32,
    sp: f32,
    fx: f32,
    fy: f32,
) {
    x = corners[i, 0];
    y = corners[i, 1];
    clip[i, 0] = x;
    clip[i, 1] = y;
    clip[i, 2] = f32(0);
    clip[i, 3] = f32(1);
    across = x / max(f32(0.00001), fx);
    high = -y / max(f32(0.00001), fy);
    along = cp - high * sp;
    beam[i, 0] = sy * along + cy * across;
    beam[i, 1] = sp + cp * high;
    beam[i, 2] = -cy * along + sy * across;
}

impl sunset(i: int, beam: tensor[f32, _, 3], color: tensor[f32, _, 4]) {
    x = beam[i, 0];
    y = beam[i, 1];
    z = beam[i, 2];
    scale = f32(1) / max(f32(1), math.sqrt(x * x + y * y + z * z));
    h = saturate(y * scale);
    a = x * scale + f32(0.22731);
    b = y * scale - f32(0.11317);
    c = z * scale + f32(0.96723);
    distance = math.sqrt(a * a + b * b + c * c);
    low = ease(h / f32(0.32));
    high = ease((h - f32(0.22)) / f32(0.59));
    glow = math.exp(-f32(4.5) * distance);
    sky = ease((distance - f32(0.038)) * f32(1000));
    r = f32(1.0) - f32(0.73) * low;
    g = f32(0.755) - f32(0.265) * low;
    blue = f32(0.52) + f32(0.14) * low;
    color[i, 0] = f32(1)
        + sky * (r + high * (f32(0.048) - r) + f32(0.31) * glow - f32(1));
    color[i, 1] = f32(0.98)
        + sky * (g + high * (f32(0.14) - g) + f32(0.23) * glow - f32(0.98));
    color[i, 2] = f32(0.83)
        + sky * (blue + high * (f32(0.28) - blue) + f32(0.11) * glow - f32(0.83));
    color[i, 3] = f32(1);
}

impl swell(
    i: int,
    grid: tensor[f32, _, 2],
    clip: tensor[f32, _, 4],
    world: tensor[f32, _, 3],
    eye_x: f32,
    eye_y: f32,
    eye_z: f32,
    cy: f32,
    sy: f32,
    cp: f32,
    sp: f32,
    fx: f32,
    fy: f32,
    seconds: f32,
    sea_x: f32,
    sea_z: f32,
) {
    px = grid[i, 0] + sea_x;
    pz = grid[i, 1] + sea_z;
    py = f32(0.06) * math.sin(-f32(2) * pz + seconds * f32(1.6) + px * f32(0.62))
        + f32(0.052) * math.cos(px * f32(1.34) + seconds);
    x = px - eye_x;
    y = py - eye_y;
    z = eye_z - pz;
    along = x * sy + z * cy;
    depth = along * cp + y * sp;
    clip[i, 0] = (x * cy - z * sy) * fx;
    clip[i, 1] = (along * sp - y * cp) * fy;
    clip[i, 2] = (depth - f32(0.12)) * (f32(700) / f32(699.88));
    clip[i, 3] = depth;
    world[i, 0] = px;
    world[i, 1] = py;
    world[i, 2] = pz;
}

impl reflection(
    i: int,
    world: tensor[f32, _, 3],
    color: tensor[f32, _, 4],
    eye_x: f32,
    eye_y: f32,
    eye_z: f32,
    seconds: f32,
) {
    x = world[i, 0];
    z = world[i, 2];
    dx = eye_x - x;
    dy = eye_y - world[i, 1];
    dz = eye_z - z;
    dist = max(f32(0.12), math.sqrt(dx * dx + dy * dy + dz * dz));
    a = z * f32(4.5) + f32(1.5) * math.sin(x * f32(1.1) + seconds) + seconds * f32(2);
    b = math.sin(x * f32(2.4) + z * f32(7.3) - seconds) * f32(0.33)
        + math.sin(z * f32(15) + f32(0.71) * x + seconds) * f32(0.16);
    c = math.sin(a + b * f32(2)) * f32(0.4) + b;
    nx = f32(0.045) * math.sin(x + f32(3) * b);
    nz = c * f32(0.18);
    k = f32(2) * (nx * dx + dy + nz * dz) / max(f32(1), nx * nx + f32(1) + nz * nz);
    glint = (
        (dx - nx * k) * f32(0.22731)
        + (k - dy) * f32(0.11317)
        + (dz - nz * k) * f32(0.96723)
    )
        / dist;
    shine = saturate(glint);
    shine2 = shine * shine;
    shine4 = shine2 * shine2;
    shine8 = shine4 * shine4;
    shine16 = shine8 * shine8;
    shine32 = shine16 * shine16;
    bloom = shine32 * shine32 * shine;
    sun = ease((glint - f32(0.996)) / f32(0.003));
    band = saturate(f32(0.48) + c - dy / dist);
    fog = ease((dist - f32(36)) / f32(79));
    r = f32(0.036) + f32(0.334) * band + f32(0.9) * bloom + sun;
    g = f32(0.18) + f32(0.4) * band + f32(0.52) * bloom + f32(0.88) * sun;
    blue = f32(0.24) + f32(0.41) * band + f32(0.21) * bloom + f32(0.65) * sun;
    color[i, 0] = r + fog * (f32(0.94) - r);
    color[i, 1] = g + fog * (f32(0.74) - g);
    color[i, 2] = blue + fog * (f32(0.55) - blue);
    color[i, 3] = f32(1);
}

impl view_ports(first: int, stop: int) -> list[Port] {
    names = [
        "eye_x",
        "eye_y",
        "eye_z",
        "cy",
        "sy",
        "cp",
        "sp",
        "fx",
        "fy",
        "seconds",
        "sea_x",
        "sea_z",
    ];
    return [Port(names[k], "uniform", k + 1) for k in range(first, stop)];
}

impl coast(plan: FramePlan) {
    clip = Port("clip", "position");
    color = Port("color", "color");
    sky = shader(
        "vertex",
        kernel(dome).code("portable"),
        [Port("corners", "fullscreen"), clip, Port("beam", "output")]
            + view_ports(3, 9),
    );
    horizon = shader(
        "fragment", kernel(sunset).code("portable"), [Port("beam", "input"), color]
    );
    plan.draw("Sunset", 3, sky, horizon, "triangles");
    positions: list[f32] = [];
    faces: list[int] = [];
    for i in range(169) {
        for j in range(169) {
            positions.extend([f32((i - 84) * 2.5), f32((j - 84) * 2.5)]);
            if i and j {
                k = 169 * i + j;
                faces.extend([k - 170, k - 169, k, k, k - 1, k - 170]);
            }
        }
    }
    plan.upload(2, 2, positions);
    ocean = shader(
        "vertex",
        kernel(swell).code("portable"),
        [Port("grid", "storage", 2), clip, Port("world", "output")] + view_ports(0, 12),
    );
    inlet = shader(
        "fragment",
        kernel(reflection).code("portable"),
        [Port("world", "input"), color] + view_ports(0, 3) + view_ports(9, 10),
    );
    vertices = len(positions) // 2;
    plan.draw(
        "Inlet",
        vertices,
        ocean,
        inlet,
        "triangles",
        indices=plan.index(vertices, faces),
        depth="write",
    );
}
