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
        {"name": "Gate lights", "id": "Signal bands", "start": 0, "end": self.end()},
    ];
}

impl Flight.moment -> int {
    return self.tour.tick if self.tour.tick >= 0 else self.race.tape.tick;
}

impl Flight.cue(tick: int, play: bool) {
    self.audio.reset();
    self.race.clock.reset();
    self.race.begin("Sequence" if play else "Paused");
    self.mode = "Dolly";
    self.camera = self.tour.sample(tick);
}

impl Flight.leave_tour {
    if self.tour.tick >= 0 {
        self.tour.tick = -1;
        self.race.clock.reset();
        if self.mode == "Dolly" {
            self.mode = "Approach";
        }
    }
}
