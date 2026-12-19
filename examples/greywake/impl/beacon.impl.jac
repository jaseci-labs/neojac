impl Flight.command(op: str, value: any) {
    if op == "select" {
        self.selected = str(value);
    } elif op == "play" {
        self.playing = value == "Live";
    } elif op == "step" {
        self.playing = False;
        self.step = True;
    } elif op == "home" or op == "camera" or op == "frame" {
        self.mode = str(value)
            if op == "camera"
            else (
                ("Channel" if self.selected == "Swell" else "Beacon")
                    if op == "frame"
                    else "Approach"
            );
        if self.mode == "Beacon" {
            self.camera = Camera(-4.0, 12.0, -6.0, yaw=-0.72, pitch=0.065);
        } elif self.mode == "Channel" {
            self.camera = Camera(-0.5, 1.15, -12.0, yaw=0.14, pitch=0.05);
        } else {
            self.camera = Camera(0.0, 8.4, -30.0, pitch=-0.095);
        }
    } elif op == "pose"
        and isinstance(value, dict)
        and value.get("mode") in ["Approach", "Beacon", "Channel"]
        and all([
            isinstance(value.get(k), int) or isinstance(value.get(k), float)
            for k in ["x", "y", "z", "yaw", "pitch", "zoom"]
        ])
        and float(value["zoom"]) > 0.0
    {
        self.mode = str(value["mode"]);
        self.camera.x = float(value["x"]);
        self.camera.y = float(value["y"]);
        self.camera.z = float(value["z"]);
        self.camera.yaw = float(value["yaw"]);
        self.camera.pitch = float(value["pitch"]);
        self.camera.fov = 1.0 / float(value["zoom"]);
    }
}

impl Flight.update(gpu: FrameGraph, dt: float) {
    if gpu.key(82) {
        self.command("home", None);
    }
    if gpu.key(32) and not self.space {
        self.playing = not self.playing;
    }
    self.space = gpu.key(32);
    (x, y) = gpu.cursor();
    c = self.camera;
    if self.dragging and gpu.button(0) {
        c.yaw += (x - self.last_x) * 3.0;
        c.pitch -= (y - self.last_y) * 2.0;
    }
    self.dragging = gpu.button(0);
    self.last_x = x;
    self.last_y = y;
    c.yaw += dt * (int(gpu.key(262)) - int(gpu.key(263)));
    c.pitch += dt * (int(gpu.key(265)) - int(gpu.key(264)));
    c.pitch = min(1.52, max(-1.52, c.pitch));
    c.fov = min(1.8, max(0.33, c.fov));
    speed = dt * (21.0 if gpu.key(340) else 7.5);
    ahead = speed * (int(gpu.key(87)) - int(gpu.key(83)));
    side = speed * (int(gpu.key(68)) - int(gpu.key(65)));
    c.x += ahead * math.sin(c.yaw) + side * math.cos(c.yaw);
    c.z += ahead * math.cos(c.yaw) - side * math.sin(c.yaw);
    c.y += speed * (int(gpu.key(69)) - int(gpu.key(81)));
    c.x = max(-48.0, min(48.0, c.x));
    c.z = max(-33.0, min(71.0, c.z));
    c.y = max(0.6, max(coast_height(c.x, c.z) + 1.25, min(56.0, c.y)));
    if self.playing or self.step {
        self.tick += 1;
        self.elapsed += dt if self.playing else 1.0 / 60;
        self.step = False;
    }
    self.sun.azimuth = 0.42 + 0.26 * math.sin(self.elapsed * 0.07);
}

impl Flight.draw(gpu: FrameGraph) {
    values = self.camera.parameters(gpu, self.sun);
    values["phase"] = self.elapsed;
    gpu.frame(values);
}

impl Flight.state(view: Inspector) -> dict[str, any] {
    notes = {
        "Swell": "Four directional waves update the ocean surface and its normals on "
            "the GPU.",
        "Camera visibility": "The view frustum selects batches of up to 64 triangles "
            "for Geometry.",
        "Sun visibility": "The shadow volume selects casters independently of the "
            "camera.",
        "Sun shadows": "Depth from the moving sun over the headland.",
        "Geometry": "Base color, metal, world position, normals, roughness and "
            "visibility.",
        "Lighting": "Directional light, reflected sky and coastal haze in linear HDR.",
        "Tone mapping": "Filmic exposure and display encoding.",
    };
    return {
        "name": "Greywake",
        "world": "Beacon Sound",
        "items": [
            view.pipeline(task, "impl/beacon.coast.impl.jac", notes[task.name])
            for task in view.gpu.passes
        ],
        "commands": ["select", "play", "step", "home", "frame", "camera", "pose"],
        "camera": self.pose(),
        "cameras": ["Approach", "Beacon", "Channel"],
        "layer": "Lit",
        "layers": ["Lit"],
        "tracks": [],
        "events": [],
        "tick": self.tick,
        "recorded": self.tick,
        "time": int(self.elapsed * 60),
        "length": max(1, self.tick),
        "mode": "Live" if self.playing else "Paused",
        "fps": 60,
        "target": "Lighting",
        "rules": "impl/beacon.impl.jac",
        "selection": self.selected,
    };
}

impl Flight.pose -> dict[str, any] {
    return {
        "mode": self.mode,
        "x": self.camera.x,
        "y": self.camera.y,
        "z": self.camera.z,
        "yaw": self.camera.yaw,
        "pitch": self.camera.pitch,
        "roll": 0.0,
        "zoom": 1.0 / self.camera.fov,
    };
}

impl run {
    view = Inspector(
        1280,
        720,
        "Greywake   •   Drag to look    WASD Fly    Q E Height    Space Pause    R "
        "Reset",
    );
    gpu = view.gpu;
    try {
        landscape(gpu);
        flight = Flight();
        def state -> dict[str, any] {
            return flight.state(view);
        }
        def command(op: str, value: any) {
            flight.command(op, value);
        }
        if "--capture" in sys.argv {
            path = sys.argv[sys.argv.index("--capture") + 1];
            for name in ["Approach", "Beacon", "Channel"] {
                flight.command("camera", name);
                flight.draw(gpu);
                with open(path + name + ".png", "wb") as out {
                    out.write(gpu.png());
                }
            }
            print(gpu.adapter, gpu.allocated(), gpu.timings());
            return;
        }
        last = time.perf_counter();
        while gpu.poll() and not gpu.key(256) {
            now = time.perf_counter();
            if not view.poll(now - last, state, command) {
                break;
            }
            flight.update(gpu, min(now - last, 0.1));
            last = now;
            flight.draw(gpu);
        }
        gpu.finish();
    } finally {
        view.close();
        gpu.close();
    }
}
