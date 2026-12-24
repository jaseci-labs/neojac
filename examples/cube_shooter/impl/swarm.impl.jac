impl jsqrt(v: float) -> float {
    if v <= 0.0 {
        return 0.0;
    }
    g = v if v > 1.0 else 1.0;
    k = 0;
    while k < 12 {
        g = 0.5 * (g + v / g);
        k += 1;
    }
    return g;
}

impl spawn_boid(w: &mut World) -> Boid {
    x = rand_range(w, -12.0, 12.0);
    y = rand_range(w, 1.0, 7.0);
    z = rand_range(w, -14.0, 4.0);
    vx = rand_range(w, -2.0, 2.0);
    vy = rand_range(w, -0.5, 0.5);
    vz = rand_range(w, -2.0, 2.0);
    return Boid(x=x, y=y, z=z, vx=vx, vy=vy, vz=vz, ax=0.0, ay=0.0, az=0.0);
}

impl update_flock(flock: &mut list[Boid], step: float) {
    n = len(flock);
    i = 0;
    while i < n {
        b = flock[i];
        cnt = 0;
        cx = 0.0;
        cy = 0.0;
        cz = 0.0;
        avx = 0.0;
        avy = 0.0;
        avz = 0.0;
        sx = 0.0;
        sy = 0.0;
        sz = 0.0;
        j = 0;
        while j < n {
            if j != i {
                o = flock[j];
                dx = o.x - b.x;
                dy = o.y - b.y;
                dz = o.z - b.z;
                d2 = dx * dx + dy * dy + dz * dz;
                if d2 < BOID_VIEW2 {
                    cnt += 1;
                    cx += o.x;
                    cy += o.y;
                    cz += o.z;
                    avx += o.vx;
                    avy += o.vy;
                    avz += o.vz;
                    if d2 < BOID_SEP2 {
                        inv = 1.0 / (d2 + 0.01);
                        sx -= dx * inv;
                        sy -= dy * inv;
                        sz -= dz * inv;
                    }
                }
            }
            j += 1;
        }
        ax = 0.0;
        ay = 0.0;
        az = 0.0;
        if cnt > 0 {
            fc = float(cnt);
            ax = (cx / fc - b.x) * 0.6 + (avx / fc - b.vx) * 0.9 + sx * 1.5;
            ay = (cy / fc - b.y) * 0.6 + (avy / fc - b.vy) * 0.9 + sy * 1.5;
            az = (cz / fc - b.z) * 0.6 + (avz / fc - b.vz) * 0.9 + sz * 1.5;
        }
        b.ax = ax - b.x * 0.08;
        b.ay = ay + (4.0 - b.y) * 0.3;
        b.az = az - (b.z + 5.0) * 0.08;
        flock[i] = b;
        i += 1;
    }
    i = 0;
    while i < n {
        b = flock[i];
        b.vx += b.ax * step;
        b.vy += b.ay * step;
        b.vz += b.az * step;
        s2 = b.vx * b.vx + b.vy * b.vy + b.vz * b.vz;
        if s2 > BOID_MAX_SPEED * BOID_MAX_SPEED {
            k = BOID_MAX_SPEED / jsqrt(s2);
            b.vx *= k;
            b.vy *= k;
            b.vz *= k;
        } elif s2 > 0.0 and s2 < BOID_MIN_SPEED * BOID_MIN_SPEED {
            k = BOID_MIN_SPEED / jsqrt(s2);
            b.vx *= k;
            b.vy *= k;
            b.vz *= k;
        }
        b.x += b.vx * step;
        b.y += b.vy * step;
        b.z += b.vz * step;
        flock[i] = b;
        i += 1;
    }
}

impl new_flock(w: &mut World, enabled: bool) -> own list[Boid] {
    flock: own list[Boid] = [];
    if enabled {
        for i in range(NUM_BOIDS) {
            flock.append(spawn_boid(w));
        }
    }
    return flock;
}
