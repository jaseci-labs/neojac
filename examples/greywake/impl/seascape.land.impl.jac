impl cliff(
    i: int,
    grid: tensor[f32, _, 4],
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
    streaming: f32,
) {
    x = grid[i, 0] - eye_x;
    y = grid[i, 1] - eye_y;
    z = eye_z - grid[i, 2];
    along = x * sy + z * cy;
    depth = along * cp + y * sp;
    clip[i, 0] = (x * cy - z * sy) * fx;
    clip[i, 1] = (along * sp - y * cp) * fy;
    clip[i, 2] = (depth - f32(0.12)) * (f32(700) / f32(699.88));
    clip[i, 3] = depth;
    fine = saturate(grid[i, 3] - f32(31));
    mid = saturate(grid[i, 3] - f32(15)) - fine;
    shade = grid[i, 3] - f32(8) - f32(24) * fine - f32(8) * mid;
    fog = f32(1) / max(f32(1), f32(1) + f32(0.000121) * (x * x + y * y + z * z));
    solid = (f32(1) - streaming) * fog;
    haze = (f32(1) - streaming) * (f32(1) - fog);
    paint[i, 0] = solid * (f32(0.12) + f32(0.16) * shade)
        + f32(0.96) * haze
        + streaming * (f32(0.41) + fine * f32(0.18) + mid * f32(0.11));
    paint[i, 1] = solid * (f32(0.19) + f32(0.17) * shade)
        + f32(0.804) * haze
        + streaming * (f32(0.42) + fine * f32(0.38) + mid * f32(0.2));
    paint[i, 2] = solid * (f32(0.25) + f32(0.17) * shade)
        + f32(0.627) * haze
        + streaming * (f32(0.52) + fine * f32(0.15) + mid * f32(0.21));
    paint[i, 3] = f32(1);
}

impl landscape(plan: FramePlan, land: TerrainWindow) {
    vertices = [f32(0)] * (land.vertices * 4);
    faces: list[int] = [];
    for cell in land.cells.values() {
        row = cell.first * 4;
        for value in cell.rows() {
            vertices[row] = f32(value);
            row += 1;
        }
        faces.extend(cell.faces());
    }
    plan.upload(1, 4, vertices);
    hills = shader(
        "vertex",
        kernel(cliff).code("portable"),
        [Port("grid", "storage", 1), Port("clip", "position"), Port("paint", "output")]
            + view_ports(0, 9)
            + [Port("streaming", "uniform", 13)],
    );
    ink = shader(
        "fragment",
        kernel(enamel).code("portable"),
        [Port("paint", "input"), Port("color", "color")],
    );
    plan.draw(
        "Islands",
        land.vertices,
        hills,
        ink,
        "triangles",
        indices=plan.index(land.vertices, faces),
        depth="write",
    );
    plan.draw(
        "Contours",
        land.vertices,
        hills,
        ink,
        "lines",
        indices=plan.index(land.vertices, edge_indices(faces)),
        depth="write",
    );
}

impl guide(
    i: int,
    points: tensor[f32, _, 3],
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
    bounds: f32,
) {
    x = points[i, 0] - eye_x;
    y = points[i, 1] - eye_y;
    z = eye_z - points[i, 2];
    along = x * sy + z * cy;
    depth = along * cp + y * sp;
    clip[i, 0] = (x * cy - z * sy) * fx;
    clip[i, 1] = (along * sp - y * cp) * fy;
    clip[i, 2] = (depth - f32(0.12)) * (f32(700) / f32(699.88));
    clip[i, 3] = depth;
    paint[i, 0] = f32(0.616) + bounds * f32(0.384);
    paint[i, 1] = f32(1) - bounds * f32(0.333);
    paint[i, 2] = f32(0.862) - bounds * f32(0.529);
    paint[i, 3] = f32(0.86);
}

impl channel(plan: FramePlan, scene: Models, land: TerrainWindow) {
    coast(plan);
    landscape(plan, land);
    harbor(plan, scene);
    capacity = 2 * 9 * FINE * FINE * 2 * 3 * 2 + 4096;
    plan.upload(3, 3, [f32(0)] * (capacity * 3));
    lines = shader(
        "vertex",
        kernel(guide).code("portable"),
        [
            Port("points", "storage", 3),
            Port("clip", "position"),
            Port("paint", "output"),
        ]
            + view_ports(0, 9)
            + [Port("bounds", "uniform", 14)],
    );
    ink = shader(
        "fragment",
        kernel(enamel).code("portable"),
        [Port("paint", "input"), Port("color", "color")],
    );
    plan.draw("Guides", capacity, lines, ink, "lines", "alpha");
}
