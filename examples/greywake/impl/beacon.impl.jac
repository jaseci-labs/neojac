impl Flight.valid(frames: any) -> bool {
    return isinstance(frames, list)
        and len(frames) <= self.race.tape.capacity
        and all([isinstance(v, int) and 0 <= v < 27 for v in frames]);
}

impl Flight.load(frames: any, tick: int) {
    self.race.tape.frames = [int(v) for v in frames];
    self.audio.reset();
    self.race.seek(tick);
    self.follow();
}

impl Flight.command(op: str, value: any) {
    if op == "capture" {
        self.take = True;
    } elif op == "recording" and self.valid(value) {
        self.load(value, 0);
    } elif op == "compare"
        and isinstance(value, dict)
        and self.valid(value.get("inputs"))
        and isinstance(value.get("tick"), int)
        and 0 <= int(value["tick"]) <= len(value["inputs"])
        and isinstance(value.get("camera"), dict)
    {
        self.comparison = value;
    } elif op == "select" {
        self.selected = str(value);
    } elif op == "play" and value in ["Live", "Paused", "Pilot", "Replay"] {
        previous = self.race.tape.tick;
        self.race.begin(str(value));
        if self.race.tape.tick < previous or value == "Pilot" {
            self.audio.reset();
        }
        if value in ["Pilot", "Replay"] {
            self.mode = "Cockpit";
        }
        self.follow();
    } elif op == "seek" and isinstance(value, int) {
        self.audio.reset();
        self.race.seek(int(value));
        self.follow();
    } elif op == "step" {
        self.race.begin("Paused");
        self.race.advance(13);
        self.follow();
    } elif op == "home" or op == "camera" or op == "frame" {
        self.mode = str(value)
            if op == "camera"
            else (
                ("Channel" if self.selected == "Swell" else "Beacon")
                    if op == "frame"
                    else "Approach"
            );
        if op == "frame" {
            for gate in self.race.course {
                if self.selected == gate.name {
                    self.mode = "Approach";
                    self.camera = Camera(gate.x, gate.y, gate.z - 7.0);
                    return;
                }
            }
        }
        if self.mode == "Cockpit" {
            self.follow();
        } elif self.mode == "Beacon" {
            self.camera = Camera(-4.0, 12.0, -6.0, yaw=-0.72, pitch=0.065);
        } elif self.mode == "Channel" {
            self.camera = Camera(-0.5, 1.15, -12.0, yaw=0.14, pitch=0.05);
        } else {
            self.camera = Camera(0.0, 8.4, -30.0, pitch=-0.095);
        }
    } elif op == "pose"
        and isinstance(value, dict)
        and value.get("mode") in ["Approach", "Beacon", "Channel", "Cockpit"]
        and all([
            isinstance(value.get(k), int) or isinstance(value.get(k), float)
            for k in ["x", "y", "z", "yaw", "pitch", "zoom"]
        ])
        and float(value["zoom"]) > 0.0
    {
        self.mode = "Approach" if value["mode"] == "Cockpit" else str(value["mode"]);
        self.camera.x = float(value["x"]);
        self.camera.y = float(value["y"]);
        self.camera.z = float(value["z"]);
        self.camera.yaw = float(value["yaw"]);
        self.camera.pitch = float(value["pitch"]);
        self.camera.fov = 1.0 / float(value["zoom"]);
    }
}

impl Flight.update(gpu: FrameGraph, ns: int) {
    dt = min(0.1, ns / 1000000000);
    race = self.race;
    if gpu.key(257) and not self.enter {
        self.audio.reset();
        race.tape.clear();
        race.seek(0);
        race.begin("Live");
        self.mode = "Cockpit";
    }
    self.enter = gpu.key(257);
    if gpu.key(82) {
        self.command("home", None);
    }
    if gpu.key(32) and not self.space {
        self.command("play", "Live" if race.mode == "Paused" else "Paused");
    }
    self.space = gpu.key(32);
    previous = len(race.hits);
    steps = 0;
    if race.mode != "Paused" {
        controls = 13;
        if self.mode == "Cockpit" {
            controls += int(gpu.key(68))
                - int(gpu.key(65))
                + 3 * (int(gpu.key(69)) - int(gpu.key(81)))
                + 9 * (int(gpu.key(87)) - int(gpu.key(83)));
        }
        steps = race.clock.advance(ns);
        for i in range(steps) {
            race.advance(controls);
            if race.mode == "Paused" {
                break;
            }
        }
    }
    title = f"Greywake   •   {race.mode}   •   {race.objective()}   •   Enter New "
        f"run    WASD Fly    Q E Height    Space Pause";
    if title != self.last_title {
        gpu.title(title);
        self.last_title = title;
    }
    if self.mode == "Cockpit" {
        self.follow();
        if steps > 0 and self.audio.online {
            self.chime(previous);
        }
        return;
    }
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
    if steps > 0 and self.audio.online {
        self.chime(previous);
    }
}

impl Flight.chime(previous: int) {
    self.audio.x = self.camera.x;
    self.audio.y = self.camera.y;
    self.audio.z = self.camera.z;
    self.audio.yaw = self.camera.yaw;
    for (i, tick) in enumerate(self.race.hits) {
        if self.race.tape.tick - tick < 2 * self.race.clock.hz {
            gate = self.race.course[i];
            source = Sound(
                gate.x,
                gate.y,
                gate.z,
                gain=0.27,
                radius=3.0,
                room=0.32,
                pitch=[1.0, 1.25, 1.5, 2.0][i],
            );
            if i >= previous {
                self.audio.play(i, self.bell, source);
            } else {
                self.audio.place(i, source);
            }
        }
    }
}

impl Flight.follow {
    if self.mode == "Cockpit" {
        b = self.race.ship;
        self.camera = Camera(b.x, b.y, b.z, pitch=-0.045, fov=1.13);
    }
}

impl Flight.draw(gpu: FrameGraph, present: bool = True) {
    elapsed = self.race.tape.tick / self.race.clock.hz;
    self.sun.azimuth = 0.42 + 0.26 * math.sin(elapsed * 0.07);
    values = self.camera.parameters(gpu, self.sun);
    values["phase"] = elapsed;
    values["cleared"] = float(len(self.race.hits));
    gpu.frame(values, present=present);
}

impl Flight.state(view: Inspector) -> dict[str, any] {
    notes = {
        "Swell": "Four directional waves update the ocean surface and its normals on "
            "the GPU.",
        "Signal bands": "Cyan light sweeps around the next hoop. Amber lies ahead and "
            "green marks completed gates.",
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
    packet: dict[str, any] = {
        "name": "Greywake",
        "world": "Beacon Sound",
        "items": [
            view.pipeline(task, "impl/beacon.coast.impl.jac", notes[task.name])
            for task in view.gpu.passes
        ] + [gate.item() for gate in self.race.course],
        "commands": [
            "select",
            "play",
            "capture",
            "recording",
            "compare",
            "seek",
            "step",
            "home",
            "frame",
            "camera",
            "pose",
        ],
        "camera": self.pose(),
        "cameras": ["Approach", "Beacon", "Channel", "Cockpit"],
        "layer": "Lit",
        "layers": ["Lit"],
        "tracks": [],
        "events": self.race.hits,
        "path": self.race.path(),
        "scenario": "Fly the channel",
        "tick": self.race.tape.tick,
        "recorded": len(self.race.tape.frames),
        "time": self.race.tape.tick,
        "length": max(1, len(self.race.tape.frames)),
        "mode": self.race.mode,
        "fps": self.race.clock.hz,
        "target": self.race.objective(),
        "rules": "impl/beacon.impl.jac",
        "selection": self.selected,
    };
    if self.take {
        self.take = False;
        self.draw(view.gpu, present=False);
        packet["capture"] = view.image();
        packet["inputs"] = self.race.tape.frames;
    }
    if self.comparison is not None {
        request: any = self.comparison;
        self.comparison = None;
        other = Flight();
        other.load(request["inputs"], int(request["tick"]));
        other.command("pose", request["camera"]);
        other.draw(view.gpu, present=False);
        packet["matched"] = {
            "capture": view.image(),
            "triangles": view.stats()["triangles"],
            "target": other.race.objective(),
        };
    }
    return packet;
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
    flight = Flight();
    try {
        landscape(gpu, flight.race.course);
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
        if "--mute" not in sys.argv {
            flight.bell = flight.audio.wave(BELL);
            if not flight.audio.listen() {
                print(
                    "Audio device unavailable. Checkpoint sounds disabled.",
                    file=sys.stderr,
                );
            }
        }
        last = time.perf_counter_ns();
        while gpu.poll() and not gpu.key(256) {
            now = time.perf_counter_ns();
            if not view.poll((now - last) / 1000000000, state, command) {
                break;
            }
            flight.update(gpu, now - last);
            last = now;
            flight.draw(gpu);
        }
        gpu.finish();
    } finally {
        flight.audio.close();
        view.close();
        gpu.close();
    }
}
