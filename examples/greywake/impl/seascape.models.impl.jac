impl pose_vertex(
    i: int,
    vertices: tensor[f32, _, 4],
    normals: tensor[f32, _, 4],
    colors: tensor[f32, _, 4],
    row0: tensor[f32, _, 4],
    row1: tensor[f32, _, 4],
    row2: tensor[f32, _, 4],
    tint: tensor[f32, _, 4],
    clip: tensor[f32, _, 4],
    paint: tensor[f32, _, 4],
    eye_x: f32,
    eye_y: f32,
    eye_z: f32,
    cy: f32,
    sy: f32,
    cp: f32,
    sp: f32,
    fx: f32,
    fy: f32,
) {
    a = vertices[i, 0];
    b = vertices[i, 1];
    c = vertices[i, 2];
    px = a * row0[i, 0] + b * row0[i, 1] + c * row0[i, 2] + row0[i, 3];
    py = a * row1[i, 0] + b * row1[i, 1] + c * row1[i, 2] + row1[i, 3];
    pz = a * row2[i, 0] + b * row2[i, 1] + c * row2[i, 2] + row2[i, 3];
    x = px - eye_x;
    y = py - eye_y;
    z = eye_z - pz;
    along = x * sy + z * cy;
    depth = along * cp + y * sp;
    alpha = tint[i, 3];
    enabled = saturate(alpha * f32(255));
    clip[i, 0] = (x * cy - z * sy) * fx;
    clip[i, 1] = (along * sp - y * cp) * fy;
    clip[i, 2] = (depth - f32(0.12)) * (f32(700) / f32(699.88)) * enabled
        - (f32(1) - enabled);
    clip[i, 3] = depth;
    u = normals[i, 0];
    v = normals[i, 1];
    w = normals[i, 2];
    nx = u * row0[i, 0] + v * row0[i, 1] + w * row0[i, 2];
    ny = u * row1[i, 0] + v * row1[i, 1] + w * row1[i, 2];
    nz = u * row2[i, 0] + v * row2[i, 1] + w * row2[i, 2];
    glow = normals[i, 3];
    light = saturate(-nx * f32(0.735) + ny * f32(0.44) - nz * f32(0.515));
    ambient = f32(0.66) + ny * f32(0.14);
    shade = (f32(1) - glow) * ambient + glow * f32(1.12);
    direct = light * (f32(1) - glow);
    keep = saturate(-tint[i, 0]);
    red = keep * colors[i, 0] + (f32(1) - keep) * tint[i, 0];
    green = keep * colors[i, 1] + (f32(1) - keep) * tint[i, 1];
    blue = keep * colors[i, 2] + (f32(1) - keep) * tint[i, 2];
    fog = f32(1) / max(f32(1), f32(1) + f32(0.000121) * (x * x + y * y + z * z));
    paint[i, 0] = red * (shade + direct * f32(0.64)) * fog + f32(0.96) * (f32(1) - fog);
    paint[i, 1] = green * (shade + direct * f32(0.49)) * fog
        + f32(0.804) * (f32(1) - fog);
    paint[i, 2] = blue * (shade + direct * f32(0.34)) * fog
        + f32(0.627) * (f32(1) - fog);
    paint[i, 3] = alpha;
}

impl enamel(i: int, paint: tensor[f32, _, 4], color: tensor[f32, _, 4]) {
    color[i, 0] = paint[i, 0];
    color[i, 1] = paint[i, 1];
    color[i, 2] = paint[i, 2];
    color[i, 3] = paint[i, 3];
}

impl edge_indices(triangles: list[int]) -> list[int] {
    lines: list[int] = [];
    for j in range(0, len(triangles), 3) {
        a = triangles[j];
        b = triangles[j + 1];
        c = triangles[j + 2];
        lines.extend([a, b, b, c, c, a]);
    }
    return lines;
}

impl harbor(plan: FramePlan, scene: Models) {
    data: list[f32] = [];
    for item in scene.parts {
        data.extend([f32(x) for x in item.vertices]);
    }
    for item in scene.parts {
        data.extend([f32(x) for x in item.normals]);
    }
    for item in scene.parts {
        data.extend([f32(x) for x in item.colors]);
    }
    data.extend([f32(x) for x in scene.matrices()]);
    plan.upload(0, 4, data);
    ink = shader(
        "fragment",
        kernel(enamel).code("portable"),
        [Port("paint", "input"), Port("color", "color")],
    );
    size = len(scene.parts);
    for (name, base, count, blend) in [
        ("Harbor", 0, scene.opaque, "opaque"),
        ("Beam", scene.opaque, scene.beam, "add"),
        (
            "Fleet",
            scene.opaque + scene.beam,
            scene.count - scene.opaque - scene.beam,
            "alpha",
        ),
    ] {
        ports = [
            Port("vertices", "storage", 0, first=base),
            Port("normals", "storage", 0, first=scene.count + base),
            Port("colors", "storage", 0, first=2 * scene.count + base),
        ];
        for (k, row) in enumerate(["row0", "row1", "row2", "tint"]) {
            ports.append(
                Port(
                    row,
                    "storage",
                    0,
                    first=3 * scene.count + k * size,
                    lookup=Lookup("vertices", 3, size),
                ),
            );
        }
        pose = shader(
            "vertex",
            kernel(pose_vertex).code("portable"),
            ports
                + [Port("clip", "position"), Port("paint", "output")]
                + view_ports(0, 9),
        );
        plan.draw(
            name,
            count,
            pose,
            ink,
            "triangles",
            blend,
            depth="write" if name == "Harbor" else "read",
        );
        if name == "Harbor" {
            plan.draw(
                "Edges",
                count,
                pose,
                ink,
                "lines",
                indices=plan.index(count, edge_indices(list(range(count)))),
                depth="write",
            );
        }
    }
}
