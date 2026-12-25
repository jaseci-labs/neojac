impl run {
    view = Inspector(
        1280,
        720,
        "Perihelion   •   Drag to orbit    ↑ ↓ Zoom    Space Pause    R Reset    F "
        "Fullscreen",
    );
    gpu = view.gpu;
    try {
        build(gpu);
        camera = Camera();
        details = notes();
        items: list[any] = [
            gpu.pipeline(task, "impl/disk.shaders.impl.jac", details[task.name])
            for task in gpu.passes
        ];
        def state -> dict[str, any] {
            return camera.snapshot(items);
        }
        def command(op: str, value: any) {
            camera.command(op, value);
        }
        toggle = False;
        last = time.perf_counter();
        while gpu.poll() and not gpu.key("Escape") {
            now = time.perf_counter();
            if not view.poll(now - last, state, command) {
                break;
            }
            gpu.follow(now - last);
            dt = min(now - last, 0.1);
            last = now;
            down = gpu.key("KeyF");
            if down and not toggle {
                gpu.set_fullscreen(not gpu.fullscreen());
            }
            toggle = down;
            (x, y) = gpu.cursor();
            keys = {
                key
                for key in [
                    "Space",
                    "KeyW",
                    "KeyS",
                    "KeyD",
                    "KeyA",
                    "KeyE",
                    "KeyQ",
                    "ArrowUp",
                    "ArrowDown",
                    "KeyR",
                ]
                if gpu.key(key)
            };
            camera.update(keys, gpu.button(0), x, y, dt);
            gpu.frame(camera.parameters(dt));
        }
        gpu.finish();
    } finally {
        view.close();
        gpu.close();
    }
}
