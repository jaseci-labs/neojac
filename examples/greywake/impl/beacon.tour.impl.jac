impl Tour.end -> int {
    return int(self.path.times[-1]);
}

impl Tour.sample(tick: int) -> Camera {
    self.tick = max(0, min(self.end(), tick));
    key = self.path.sample(float(self.tick));
    return Camera(key[0], key[1], key[2], yaw=key[3], pitch=key[4], fov=key[5]);
}

impl Tour.tracks -> list[dict[str, any]] {
    return [
        {
            "name": "Waterline",
            "id": "Swell",
            "start": 0,
            "end": int(self.path.times[1]),
        },
        {
            "name": "Lantern rise",
            "id": "Geometry",
            "start": int(self.path.times[1]),
            "end": int(self.path.times[3]),
        },
        {
            "name": "Pull back",
            "id": "Lighting",
            "start": int(self.path.times[3]),
            "end": self.end(),
        },
        {"name": "Channel buoy", "id": "Mooring", "start": 0, "end": self.end()},
        {"name": "Windward", "id": "Windward", "start": 0, "end": self.end()},
        {"name": "Gate lights", "id": "Signal bands", "start": 0, "end": self.end()},
    ];
}

impl Flight.moment -> int {
    return self.tour.tick if self.tour.tick >= 0 else self.race.tape.tick;
}

impl Flight.cue(tick: int, play: bool) {
    if self.mode != "Dolly" {
        self.tour.saved_camera = self.camera;
        self.tour.saved_mode = self.mode;
        if self.audio.online {
            self.audio.reset();
        }
    }
    self.tour.clock.reset();
    self.race.begin("Sequence" if play else "Paused");
    self.mode = "Dolly";
    self.camera = self.tour.sample(tick);
}

impl Flight.leave_tour {
    if self.tour.tick >= 0 {
        self.tour.tick = -1;
        if self.mode == "Dolly" {
            self.camera = self.tour.saved_camera;
            self.mode = self.tour.saved_mode;
        }
    }
}

impl record_tour -> bytes {
    gpu = WebGraph(1280, 720);
    flight = Flight();
    flight.landscape(gpu, "");
    stills: list[list[list[tuple[str, float]]]] = [];
    for tick in range(flight.tour.end() + 1) {
        eye = flight.tour.sample(tick);
        flight.camera = eye;
        flight.focus_rock(True);
        values = flight.animate(gpu);
        moving = eye.parameters(gpu, flight.sun, flight.history);
        values.update(moving);
        history = Temporal();
        changes: list[list[tuple[str, float]]] = [];
        previous = moving;
        for sample in range(STILL_SAMPLES) {
            pose = eye.parameters(gpu, flight.sun, history);
            changes.append([
                (name, value)
                for (name, value) in pose.items()
                if value != previous[name]
            ]);
            previous = pose;
        }
        stills.append(changes);
        gpu.keyframe(values, flight.omitted(gpu.height));
    }
    return gpu.pack({
        "fps": flight.race.clock.hz,
        "tracks": flight.tour.tracks(),
        "stills": stills,
        "notes": flight.directions(),
        "sources": {task.name: flight.source(task.name) for task in gpu.passes},
        "assets": flight.assets,
        "mooring": [state.inspect() for state in flight.buoy.states],
    });
}
