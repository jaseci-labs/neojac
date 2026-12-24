impl sim_input(w: &mut World, frame: int, step: float) {
    turn = 90.0 * step;
    yaw = w.yaw + turn;
    if yaw >= 360.0 {
        yaw -= 360.0;
    }
    tilt = (frame // 420) % 3;
    pitch = w.pitch;
    if tilt == 0 {
        pitch += turn * 0.25;
    } elif tilt == 1 {
        pitch -= turn * 0.25;
    }
    stride = (frame // 240) % 4;
    move(
        w,
        step,
        yaw,
        pitch,
        int(stride == 0) - int(stride == 2),
        int(stride == 1) - int(stride == 3),
    );
    w.px = max(-20.0, min(20.0, w.px));
    w.pz = max(-20.0, min(20.0, w.pz));
}

impl mix3(digest: int, x: float, y: float, z: float) -> int {
    ix = int(x * 8.0) + 8000;
    iy = int(y * 8.0) + 8000;
    iz = int(z * 8.0) + 8000;
    return (((digest * 31 + ix) * 31 + iy) * 31 + iz) % DIGEST_MOD;
}

impl quad(
    digest: int,
    x0: float,
    y0: float,
    z0: float,
    x1: float,
    y1: float,
    z1: float,
    x2: float,
    y2: float,
    z2: float,
    x3: float,
    y3: float,
    z3: float,
) -> int {
    digest = mix3(digest, x0, y0, z0);
    digest = mix3(digest, x1, y1, z1);
    digest = mix3(digest, x2, y2, z2);
    digest = mix3(digest, x0, y0, z0);
    digest = mix3(digest, x2, y2, z2);
    digest = mix3(digest, x3, y3, z3);
    return digest;
}

impl shade(c: int, pct: int) -> int {
    v = c * pct // 100;
    return v if v < 255 else 255;
}

impl mix_color(digest: int, r: int, g: int, b: int, pct: int) -> int {
    return (((digest * 31 + shade(r, pct)) * 31 + shade(g, pct)) * 31 + shade(b, pct))
        % DIGEST_MOD;
}

impl emit_box(
    digest: int,
    cx: float,
    cy: float,
    cz: float,
    sx: float,
    sy: float,
    sz: float,
    r: int,
    g: int,
    b: int,
) -> int {
    hx = sx * 0.5;
    hy = sy * 0.5;
    hz = sz * 0.5;
    x0 = cx - hx;
    x1 = cx + hx;
    y0 = cy - hy;
    y1 = cy + hy;
    z0 = cz - hz;
    z1 = cz + hz;

    digest = mix_color(digest, r, g, b, 100);
    digest = quad(digest, x0, y1, z1, x1, y1, z1, x1, y1, z0, x0, y1, z0);
    digest = mix_color(digest, r, g, b, 85);
    digest = quad(digest, x0, y0, z1, x1, y0, z1, x1, y1, z1, x0, y1, z1);
    digest = quad(digest, x1, y0, z0, x0, y0, z0, x0, y1, z0, x1, y1, z0);
    digest = mix_color(digest, r, g, b, 70);
    digest = quad(digest, x1, y0, z1, x1, y0, z0, x1, y1, z0, x1, y1, z1);
    digest = quad(digest, x0, y0, z0, x0, y0, z1, x0, y1, z1, x0, y1, z0);
    digest = mix_color(digest, r, g, b, 45);
    digest = quad(digest, x0, y0, z0, x1, y0, z0, x1, y0, z1, x0, y0, z1);
    return digest;
}

impl emit_floor(digest: int, half: int, step: float) -> int {
    ext = float(half) * step;
    i = -half;
    while i <= half {
        f = float(i) * step;
        digest = mix3(digest, f, 0.0, -ext);
        digest = mix3(digest, f, 0.0, ext);
        digest = mix3(digest, -ext, 0.0, f);
        digest = mix3(digest, ext, 0.0, f);
        i += 1;
    }
    return digest;
}

impl emit_frame(w: &World, digest: int) -> int {
    digest = mix3(digest, w.px, w.py, w.pz);
    digest = mix3(digest, w.yaw, w.pitch, 1.6);
    digest = emit_floor(digest, 20, 1.5);
    for ti in range(len(w.talive)) {
        if w.talive[ti] {
            digest = emit_box(
                digest, w.tx[ti], w.ty[ti], w.tz[ti], 1.4, 1.4, 1.4, 235, 80, 60
            );
        }
    }
    for bi in range(len(w.blife)) {
        if w.blife[bi] > 0.0 {
            digest = emit_box(
                digest, w.bpx[bi], w.bpy[bi], w.bpz[bi], 0.22, 0.22, 0.22, 250, 220, 90
            );
        }
    }
    return digest;
}

impl run(frames_n: int) -> int {
    w: own World = new_world();
    step = 1.0 / 240.0;
    digest = 0;
    frame = 0;
    while frame < frames_n {
        sim_input(&mut w, frame, step);
        advance(&mut w, step, True);
        digest = emit_frame(&w, digest);
        frame += 1;
    }

    print("score:" + str(w.score) + " shots:" + str(w.shots));
    return (digest * 31 + w.score) % DIGEST_MOD;
}
