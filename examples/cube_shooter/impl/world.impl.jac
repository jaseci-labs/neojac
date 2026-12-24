impl jcos(a: float) -> float {
    twopi = 6.283185307179586;
    pi = 3.141592653589793;
    while a > pi {
        a -= twopi;
    }
    while a < -pi {
        a += twopi;
    }
    x2 = a * a;
    x4 = x2 * x2;
    x6 = x4 * x2;
    x8 = x4 * x4;
    x10 = x8 * x2;
    x12 = x8 * x4;
    return 1.0
        - x2 / 2.0
        + x4 / 24.0
        - x6 / 720.0
        + x8 / 40320.0
        - x10 / 3628800.0
        + x12 / 479001600.0;
}

impl jsin(a: float) -> float {
    return jcos(a - 1.5707963267948796);
}

impl rand01(w: &mut World) -> float {
    w.rng = (w.rng * 1103515245 + 12345) % 2147483648;
    return float(w.rng) / 2147483648.0;
}

impl rand_range(w: &mut World, lo: float, hi: float) -> float {
    return lo + rand01(w) * (hi - lo);
}

impl respawn(w: &mut World, i: int) {
    w.tx[i] = rand_range(w, -14.0, 14.0);
    w.tbase[i] = rand_range(w, 1.0, 5.0);
    w.tz[i] = rand_range(w, -16.0, 2.0);
    w.tphase[i] = rand_range(w, 0.0, 6.28);
    w.ty[i] = w.tbase[i];
    w.talive[i] = True;
}

impl fire(w: &mut World) {
    yaw_r = w.yaw * DEG2RAD;
    pitch_r = w.pitch * DEG2RAD;
    cp = jcos(pitch_r);
    dx = -jsin(yaw_r) * cp;
    dy = jsin(pitch_r);
    dz = -jcos(yaw_r) * cp;
    speed = 40.0;
    for i in range(len(w.blife)) {
        if w.blife[i] <= 0.0 {
            w.bpx[i] = w.px;
            w.bpy[i] = w.py;
            w.bpz[i] = w.pz;
            w.bvx[i] = dx * speed;
            w.bvy[i] = dy * speed;
            w.bvz[i] = dz * speed;
            w.blife[i] = 2.0;
            w.shots += 1;
            return;
        }
    }
}

impl update_bullets(w: &mut World, step: float) {
    for bi in range(len(w.blife)) {
        if w.blife[bi] > 0.0 {
            w.bpx[bi] += w.bvx[bi] * step;
            w.bpy[bi] += w.bvy[bi] * step;
            w.bpz[bi] += w.bvz[bi] * step;
            w.blife[bi] -= step;
            for ti in range(len(w.talive)) {
                if w.talive[ti] {
                    ddx = w.bpx[bi] - w.tx[ti];
                    ddy = w.bpy[bi] - w.ty[ti];
                    ddz = w.bpz[bi] - w.tz[ti];
                    if ddx * ddx + ddy * ddy + ddz * ddz < 1.4 {
                        w.talive[ti] = False;
                        w.blife[bi] = 0.0;
                        w.score += 1;
                        respawn(w, ti);
                    }
                }
            }
        }
    }
}

impl bob_targets(w: &mut World) {
    for ti in range(len(w.talive)) {
        w.ty[ti] = w.tbase[ti] + 0.4 * jsin(w.world_t * 1.5 + w.tphase[ti]);
    }
}

impl new_world -> own World {
    w: own World = World();
    for i in range(7) {
        w.tx.append(0.0);
        w.ty.append(0.0);
        w.tz.append(0.0);
        w.tbase.append(0.0);
        w.tphase.append(0.0);
        w.talive.append(False);
        respawn(&mut w, i);
    }
    for i in range(24) {
        w.bpx.append(0.0);
        w.bpy.append(0.0);
        w.bpz.append(0.0);
        w.bvx.append(0.0);
        w.bvy.append(0.0);
        w.bvz.append(0.0);
        w.blife.append(0.0);
    }

    return w;
}

impl move(
    w: &mut World, step: float, yaw: float, pitch: float, forward: int, side: int
) {
    w.yaw = yaw;
    w.pitch = max(-85.0, min(85.0, pitch));
    angle = yaw * DEG2RAD;
    dx = -jsin(angle);
    dz = -jcos(angle);
    distance = 8.0 * step;
    w.px += dx * distance * forward;
    w.pz += dz * distance * forward;
    w.px -= dz * distance * side;
    w.pz += dx * distance * side;
}

impl advance(w: &mut World, step: float, shooting: bool) {
    w.world_t += step;
    w.fire_cd -= step;
    if shooting and w.fire_cd <= 0.0 {
        fire(w);
        w.fire_cd = 0.14;
    }
    update_bullets(w, step);
    bob_targets(w);
}
