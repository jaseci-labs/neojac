impl Tour.end -> int {
    return int(self.path.times[-1]);
}

impl Tour.position(hz: int) -> float {
    if self.origin < 0.0 {
        return -1.0;
    }
    return min(float(self.end()), self.origin + self.elapsed_ns * hz / 1000000000);
}

impl Tour.sample(at: float) -> Camera {
    self.elapsed_ns = 0;
    self.origin = max(0.0, min(float(self.end()), at));
    return self.view(self.origin);
}

impl Tour.advance(ns: int, hz: int) -> Camera {
    self.elapsed_ns += ns;
    return self.view(self.position(hz));
}

impl Tour.view(at: float) -> Camera {
    key = self.path.sample(at);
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
        {"name": "Gate lights", "id": "Next hoop", "start": 0, "end": self.end()},
    ];
}

impl Flight.position -> float {
    at = self.tour.position(self.race.clock.hz);
    return at if at >= 0.0 else float(self.race.tape.tick);
}

impl Flight.moment -> int {
    return int(self.position() + 0.5);
}

impl Flight.cue(at: float, play: bool) {
    if self.mode != "Dolly" {
        self.tour.saved_camera = self.camera;
        self.tour.saved_mode = self.mode;
        if self.audio.online {
            self.audio.reset();
        }
    }
    self.race.begin("Sequence" if play else "Paused");
    self.mode = "Dolly";
    self.camera = self.tour.sample(at);
}

impl Flight.leave_tour {
    if self.tour.origin >= 0.0 {
        self.tour.origin = -1.0;
        if self.mode == "Dolly" {
            self.camera = self.tour.saved_camera;
            self.mode = self.tour.saved_mode;
        }
    }
}
