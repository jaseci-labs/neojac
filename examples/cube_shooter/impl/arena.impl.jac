impl `init(enabled: bool) -> own Scene {
    game: own Scene = Scene();
    game.flock = new_flock(&mut game.world, enabled);
    return game;
}

impl shutdown(game: own Scene) {}

impl frame(
    game: &mut Scene,
    steps: int,
    dt: float,
    forward: int,
    side: int,
    turn: int,
    tilt: int,
    dx: float,
    dy: float,
    fire: bool,
) -> int {
    for tick in range(steps) {
        yaw = game.world.yaw + turn * 90.0 * dt - (dx * 0.12 if tick == 0 else 0.0);
        pitch = game.world.pitch + tilt * 90.0 * dt - (dy * 0.12 if tick == 0 else 0.0);
        move(&mut game.world, dt, yaw, pitch, forward, side);
        advance(&mut game.world, dt, fire);
        update_flock(&mut game.flock, dt);
    }
    pack(&mut game.data, &game.world, &game.flock);
    return __list_data_ptr(game.data);
}

impl score(game: &Scene) -> int {
    return game.world.score;
}

impl shots(game: &Scene) -> int {
    return game.world.shots;
}

impl data_size(game: &Scene) -> int {
    return len(game.data);
}

impl box(data: &mut list[f32], x: float, y: float, z: float, size: float, color: int) {
    data.append(f32(x));
    data.append(f32(y));
    data.append(f32(-z));
    data.append(f32(0));
    data.append(f32(size));
    data.append(f32(size));
    data.append(f32(size));
    data.append(f32(0));
    data.append(f32(((color >> 24) & 255) / 255.0));
    data.append(f32(((color >> 16) & 255) / 255.0));
    data.append(f32(((color >> 8) & 255) / 255.0));
    data.append(f32((color & 255) / 255.0));
}

impl pack(data: &mut list[f32], w: &World, flock: &list[Boid]) {
    data.clear();
    data.append(f32(w.px));
    data.append(f32(w.py));
    data.append(f32(-w.pz));
    data.append(f32(-w.yaw * DEG2RAD));
    data.append(f32(w.pitch * DEG2RAD));
    data.append(f32(len(flock)));
    for i in range(len(w.talive)) {
        if w.talive[i] {
            box(data, w.tx[i], w.ty[i], w.tz[i], 1.4, 0xeb503cff);
        }
    }
    for i in range(len(w.blife)) {
        if w.blife[i] > 0.0 {
            box(data, w.bpx[i], w.bpy[i], w.bpz[i], 0.22, 0xfadc5aff);
        }
    }
    for b in flock {
        data.append(f32(b.x));
        data.append(f32(b.y));
        data.append(f32(-b.z));
        data.append(f32(b.x - b.vx * 0.12));
        data.append(f32(b.y - b.vy * 0.12));
        data.append(f32(b.vz * 0.12 - b.z));
    }
}
