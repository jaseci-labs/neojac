impl beacon_yard -> Yard {
    text = BEACON.decode();
    yard = Yard(parse_scene(text), {HOOP_MESH: shell(build_hoop().points)});
    yard.scene.source = text;
    return yard;
}

impl build_hoop -> Mesh {
    mesh = Mesh();
    trim = Material(0.12, 0.12, 0.12, 0.23, 0.35);
    for k in range(48) {
        a = k * math.pi / 24;
        u = math.cos(a);
        v = math.sin(a);
        for j in range(8) {
            b = j * math.pi / 4;
            r = HOOP_RADIUS + 0.095 * (1 + math.cos(b));
            mesh.vertex(
                r * u,
                r * v,
                0.095 * math.sin(b),
                math.cos(b) * u,
                math.cos(b) * v,
                math.sin(b),
                trim,
            );
            n = 8 * k;
            m = 8 * ((k + 1) % 48);
            after = (j + 1) % 8;
            mesh.triangle(n + j, m + j, m + after);
            mesh.triangle(n + j, m + after, n + after);
        }
    }
    return mesh;
}
