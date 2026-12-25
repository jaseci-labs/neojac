impl play(view: View) {
    w: own World = new_world();
    flock: own list[Boid] = new_flock(
        &mut w, cube_flock(view) or "--flock" in sys.argv
    );
    while True {
        step = cube_step(view);
        if step < 0.0 {
            break;
        }
        turn = 90.0 * step;
        yaw = w.yaw
            + (int(cube_key(view, KEY_LEFT)) - int(cube_key(view, KEY_RIGHT))) * turn
            + cube_yaw(view);
        pitch = w.pitch
            + (int(cube_key(view, KEY_UP)) - int(cube_key(view, KEY_DOWN))) * turn
            + cube_pitch(view);
        forward = int(cube_key(view, KEY_W)) - int(cube_key(view, KEY_S));
        side = int(cube_key(view, KEY_D)) - int(cube_key(view, KEY_A));
        move(&mut w, step, yaw, pitch, forward, side);
        advance(&mut w, step, cube_key(view, KEY_SPACE));
        for i in range(len(w.talive)) {
            if w.talive[i] {
                cube_box(view, w.tx[i], w.ty[i], w.tz[i], 1.4, 0xeb503cff);
            }
        }
        for i in range(len(w.blife)) {
            if w.blife[i] > 0.0 {
                cube_box(view, w.bpx[i], w.bpy[i], w.bpz[i], 0.22, 0xfadc5aff);
            }
        }
        update_flock(&mut flock, step);
        for b in flock {
            cube_trail(view, b.x, b.y, b.z, b.vx, b.vy, b.vz);
        }
        cube_present(view, w.px, w.py, w.pz, w.yaw, w.pitch, w.score);
    }
}
