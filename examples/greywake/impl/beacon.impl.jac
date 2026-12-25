impl Flight.postinit {
    self.race = AirRace(self.yard.course());
    self.buoy = Mooring(self.yard.marker(), self.yard.rope());
}

impl Flight.arrange {
    self.yard.refresh();
    self.race.reroute(self.yard.course());
    place = self.yard.marker();
    rope = self.yard.rope();
    if self.buoy.place != place or self.buoy.rope != rope {
        self.buoy = Mooring(place, rope);
    }
    self.audio.reset();
    self.follow();
}

impl Flight.load(frames: any, tick: int) {
    self.leave_tour();
    self.race.tape.frames = [int(v) for v in frames];
    self.audio.reset();
    self.race.seek(tick);
    self.follow();
}

impl valid_camera(value: any) -> bool {
    return isinstance(value, dict)
        and value.get("mode") in [
            "Free",
            "Approach",
            "Beacon",
            "Channel",
            "Cockpit",
            "Dolly",
            "Cutter",
        ]
        and all([
            (isinstance(value.get(k), int) or isinstance(value.get(k), float))
                and math.isfinite(float(f32(value[k])))
            for k in ["x", "y", "z", "yaw", "pitch", "zoom"]
        ])
        and float(value["zoom"]) > 0.0
        and 0.0 < float(f32(1.0 / float(value["zoom"]))) < math.pi
        and value.get("roll", 0.0) == 0.0;
}

impl preset(name: str) -> Camera {
    if name == "Beacon" {
        return Camera(-4.0, 12.0, -6.0, yaw=-0.72, pitch=0.065);
    }
    if name == "Channel" {
        return Camera(-0.5, 1.15, -12.0, yaw=0.14, pitch=0.05);
    }
    if name == "Approach" {
        return Camera(0.0, 8.4, -30.0, pitch=-0.095);
    }
    raise ValueError("unknown camera preset");
}

impl Flight.commands -> list[str] {
    if self.duel is not None {
        return ["select", "camera", "pose", "home", "frame", "leave"];
    }
    return [
        "select",
        "play",
        "capture",
        "recording",
        "compare",
        "seek",
        "time",
        "home",
        "frame",
        "camera",
        "pose",
    ]
        + (["step"] if self.race.can_advance() else [])
        + SCENE_COMMANDS;
}

impl Flight.command(op: str, value: any) {
    if self.duel is not None
        and (op not in self.commands() or (op == "camera" and value == "Dolly"))
    {
        return;
    }
    if op in ["home", "camera", "pose", "frame", "seek", "time", "recording", "leave"]
        or (op == "play" and value in ["Replay", "Pilot", "Sequence"])
    {
        self.history.reset();
    }
    if op in SCENE_COMMANDS {
        if self.yard.editor.command(op, value) {
            self.arrange();
        }
        return;
    }
    duel = self.duel;
    if op == "leave" and duel is not None {
        duel.close();
        self.duel = None;
        tick = duel.prediction.confirmed;
        self.load(self.race.tape.frames[:tick], tick);
    } elif op == "capture" {
        self.take = True;
    } elif op == "recording" and self.race.valid(value) {
        self.load(value, 0);
    } elif op == "compare"
        and isinstance(value, dict)
        and self.race.valid(value.get("inputs"))
        and isinstance(value.get("tick"), int)
        and 0 <= int(value["tick"]) <= len(value["inputs"])
        and valid_camera(value.get("camera"))
        and value.get("layer") == "Lit"
        and value.get("isolated", False) == False
        and isinstance(value.get("size"), list)
        and len(value["size"]) == 2
        and all([isinstance(n, int) and n > 0 for n in value["size"]])
        and isinstance(value.get("time"), int)
        and 0 <= int(value["time"]) <= self.race.tape.capacity
        and (
            isinstance(value["camera"].get("sequence"), int)
            or isinstance(value["camera"].get("sequence"), float)
        )
        and (
            (value["camera"]["sequence"] == -1 and value["time"] == value["tick"])
            or (
                0.0 <= float(value["camera"]["sequence"]) <= self.tour.end()
                and int(float(value["camera"]["sequence"]) + 0.5) == value["time"]
            )
        )
    {
        self.comparison = value;
    } elif op == "select" {
        self.selected = str(value);
    } elif op == "time" and isinstance(value, int) {
        self.cue(int(value), False);
    } elif op == "play" and value == "Sequence" {
        at = self.tour.position(self.race.clock.hz);
        self.cue(at if 0.0 <= at < self.tour.end() else 0.0, True);
    } elif op == "play" and value in ["Live", "Paused", "Pilot", "Replay"] {
        if value != "Paused" {
            self.leave_tour();
        }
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
        self.leave_tour();
        self.audio.reset();
        self.race.seek(int(value));
        self.follow();
    } elif op == "step" and self.race.can_advance() {
        self.leave_tour();
        self.race.begin("Paused");
        self.race.advance(13);
        self.follow();
    } elif op == "camera" and value == "Dolly" {
        self.cue(max(0.0, self.tour.position(self.race.clock.hz)), False);
    } elif op == "home" or op == "camera" or op == "frame" {
        if op == "camera"
            and value not in [
                "Free",
                "Approach",
                "Beacon",
                "Channel",
                "Cockpit",
                "Cutter",
            ]
        {
            return;
        }
        self.dragging = False;
        if self.race.mode == "Sequence" {
            self.race.begin("Paused");
        }
        self.mode = str(value)
            if op == "camera"
            else (
                {
                    "Windward": "Cutter",
                    "Sailboat": "Cutter",
                    "Swell": "Channel",
                    "Ocean": "Channel",
                }.get(self.selected, "Beacon")
                    if op == "frame"
                    else "Approach"
            );
        if op == "frame" {
            if self.selected in ["Mooring", "Buoy", self.yard.moored()] {
                self.mode = "Free";
                (x, _, z) = self.buoy.place;
                self.camera = Camera(
                    x + 0.48, 1.07, z - 4.05, yaw=-0.26, pitch=0.05, fov=1.0
                );
                return;
            }
            if self.selected == "Headland" {
                self.mode = "Free";
                self.camera = Camera(
                    -8.0,
                    max(5.7, coast_height(-8.0, -0.5) + 1.25),
                    -0.5,
                    yaw=-0.48,
                    pitch=-0.3,
                );
                return;
            }
            if self.selected in self.woodland {
                self.mode = "Free";
                island = Grove(self.selected);
                for cell in self.woodland[self.selected].groves {
                    island.trees.extend(cell.trees);
                }
                self.camera = island.frame();
                return;
            }
            if self.selected in self.groves {
                self.mode = "Free";
                self.camera = self.groves[self.selected].frame();
                return;
            }
            for gate in self.race.course {
                if self.selected == gate.id {
                    self.mode = "Free";
                    (nx, ny, nz) = gate.facing;
                    back = 7.0 * gate.radius / HOOP_RADIUS;
                    self.camera = Camera(
                        gate.x - back * nx,
                        gate.y - back * ny,
                        gate.z - back * nz,
                        yaw=math.atan2(nx, nz),
                        pitch=math.asin(max(-1.0, min(1.0, ny))),
                    );
                    return;
                }
            }
        }
        if self.mode in ["Cockpit", "Cutter"] {
            self.follow();
        } elif self.mode != "Free" {
            self.camera = preset(self.mode);
        }
    } elif op == "pose" and valid_camera(value) {
        if self.race.mode == "Sequence" {
            self.race.begin("Paused");
        }
        self.dragging = False;
        self.mode = "Free"
            if value["mode"] in ["Cockpit", "Dolly", "Cutter"]
            else str(value["mode"]);
        self.camera.x = float(value["x"]);
        self.camera.y = float(value["y"]);
        self.camera.z = float(value["z"]);
        self.camera.yaw = float(value["yaw"]);
        self.camera.pitch = float(value["pitch"]);
        self.camera.fov = 1.0 / float(value["zoom"]);
    }
}

impl Flight.thrust -> int {
    if self.mode != "Cockpit" {
        return 13;
    }
    return thrust_frame(
        round(self.controls.axis("left", "right")),
        round(self.controls.axis("descend", "climb")),
        round(self.controls.axis("reverse", "forward")),
    );
}

impl Flight.update(gpu: FrameGraph, ns: int) {
    dt = min(0.1, ns / 1000000000);
    race = self.race;
    actions = self.controls;
    gpu.controls(actions);
    if self.duel is not None and actions.pressed("leave") {
        self.command("leave", None);
    }
    if self.duel is None and actions.pressed("launch") {
        self.audio.reset();
        self.leave_tour();
        race.tape.clear();
        race.seek(0);
        race.begin("Live");
        self.mode = "Cockpit";
    }
    if actions.pressed("home") {
        self.command("home", None);
    }
    if actions.pressed("pause") {
        resume = "Sequence" if self.mode == "Dolly" else "Live";
        self.command("play", resume if race.mode == "Paused" else "Paused");
    }
    previous = len(race.hits);
    steps = 0;
    duel = self.duel;
    controls = self.thrust();
    if duel is not None {
        before = race.tape.tick;
        duel.update(race, controls, ns);
        steps = race.tape.tick - before;
    } elif race.mode == "Sequence" {
        self.camera = self.tour.advance(ns, race.clock.hz);
        if self.position() >= self.tour.end() {
            race.begin("Paused");
        }
    } elif race.mode != "Paused" {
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
    if duel is not None {
        role = f"P{duel.lane}   •   " if duel.lane else "";
        title = f"Greywake   •   {role}{duel.phase}   •   {duel.target(race)}   •   "
            f"Rival {len(duel.rival.hits)}/{len(race.course)}   •   {duel.latency} "
            f"ms   •   L Leave race";
    }
    if title != self.last_title {
        gpu.title(title);
        self.last_title = title;
    }
    if self.mode == "Dolly" {
        return;
    }
    if self.mode in ["Cockpit", "Cutter"] {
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
    c.yaw += dt * actions.axis("pan left", "pan right");
    c.pitch += dt * actions.axis("tilt down", "tilt up");
    c.pitch = min(1.52, max(-1.52, c.pitch));
    c.fov = min(1.8, max(0.33, c.fov));
    speed = dt * (21.0 if "boost" in actions.active else 7.5);
    ahead = speed * actions.axis("reverse", "forward");
    side = speed * actions.axis("left", "right");
    c.x += ahead * math.sin(c.yaw) + side * math.cos(c.yaw);
    c.z += ahead * math.cos(c.yaw) - side * math.sin(c.yaw);
    c.y += speed * actions.axis("descend", "climb");
    c.x = max(-96.0, min(96.0, c.x));
    c.z = max(-60.0, min(115.0, c.z));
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
                pitch=gate.pitch,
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
        eye = self.race.cockpit();
        self.camera = Camera(eye.x, eye.y, eye.z, pitch=eye.pitch, fov=eye.fov);
    } elif self.mode == "Cutter" {
        vessel = self.patrol.pose(self.position() / self.race.clock.hz);
        m = vessel.matrix();
        yaw = math.atan2(m[2], m[10]) - 1.08;
        x = vessel.x - 7.2 * math.sin(yaw);
        z = vessel.z - 7.2 * math.cos(yaw);
        y = max(2.5, coast_height(x, z) + 1.5);
        self.camera = Camera(
            x, y, z, yaw=yaw, pitch=math.atan2(1.7 - y, 7.2), fov=0.88
        );
    }
}

impl Flight.omitted(height: int) -> set[str] {
    hidden = self.canopy.hidden(
        self.eye(), height, CANOPY_PIXELS, TREE_RANGE + TREE_LEAD
    );
    return {name.removeprefix("Forest/") for name in hidden};
}

impl Flight.animate(gpu: FramePlan) -> dict[str, float] {
    elapsed = self.position() / self.race.clock.hz;
    self.yard.light(len(self.race.hits));
    motion = self.buoy.sample(self.position(), self.race.clock.hz);
    self.objects.move("Mooring", motion.pose.matrix());
    self.patrol.bend(self.objects, elapsed);
    return {"phase": elapsed};
}

impl Flight.eye -> Camera {
    c = self.camera;
    seen = self.finder.look(c, 0.0);
    return Camera(
        seen.x,
        seen.y,
        seen.z,
        seen.yaw,
        seen.pitch,
        seen.fov,
        c.near,
        c.far,
        c.exposure,
        c.bloom,
        c.detail_pixels,
    );
}

impl Flight.draw(gpu: FrameGraph, present: bool = True) {
    eye = self.eye();
    (duel, objects, trees) = (self.duel, self.objects, self.trees);
    settle = not present or not gpu.frames;
    if trees is not None {
        trees.update(objects, eye, settle);
    }
    hidden = self.omitted(gpu.height);
    for name in list(self.groves) + list(self.woodland) {
        for key in self.section(name) {
            objects.show(key, name not in hidden);
        }
    }
    if self.rival_radius > 0.0 {
        rival = duel.pose() if duel is not None else Transform();
        objects.move("Rival", rival.matrix());
        objects.show(
            "Rival", duel is not None and duel.visible(eye, rival, self.rival_radius)
        );
    }
    if objects.outgrown {
        gpu.restart();
        self.install(gpu);
        self.history.reset();
    }
    values = self.animate(gpu);
    self.focus_rock(settle);
    if not present {
        self.history.reset();
    }
    for sample in range(1 if present else STILL_SAMPLES) {
        values.update(
            eye.parameters(
                gpu, daylight(self.position() / self.race.clock.hz), self.history
            ),
        );
        gpu.place(objects);
        gpu.frame(values, present=present, reset_history=self.history.sample == 1);
    }
}

impl Flight.directions -> dict[str, str] {
    notes = {
        "Swell": "Twelve waves break along the shore and filter to the local mesh "
            "spacing on the GPU.",
        HOOP_MESH: "Amber bands mark the hoops that lie ahead.",
        HOOP_NEXT: "Cyan light sweeps around the next hoop.",
        HOOP_PASSED: "Green bands mark the gates already cleared.",
        "Placed clusters": "Move the bounds of each object's clusters to where the "
            "object is. Every view tests the same bounds.",
        "Figures": f"A sailing cutter follows a {round(self.patrol.total, 1)} m route "
            f"through {self.patrol.faces} navigable triangles. The hull follows the "
            f"waves. Three joints trim the main and jib while keeping the sails "
            f"attached to the mast.",
        "Camera visibility": f"Meshlets group up to 64 nearby triangles and 64 "
            f"vertices. {len(self.groves)} groves switch detail at {TREE_RANGE} m in "
            f"both views.",
        "Sun visibility": "The shadow volume selects casters independently of the "
            "camera.",
        "Sky light": "Sum the sky's light from every direction.",
        "Probe rays": "Send 64 rays from each of 768 probes, an eighth of them, into "
            "the triangles of the coast.",
        "Probe hits": "Light what each ray meets with the sun or a lamp, and with the "
            "light the probes already hold.",
        "Probe shadows": "Trace from each lit point back to its light.",
        "Probe sight": "Keep how far each probe sees in 64 directions, so that light "
            "stays on its side of a wall.",
        "Probe light": "Blend the rays into the light and the openness of each probe.",
        "Contact shadows": "Trace a short ray toward the sun for fine shading at the "
            "feet of visible objects.",
        "Sun shadows": "Depth from the moving sun over the headland.",
        "Geometry": "Project each surface in both camera poses to find motion and "
            "previous depth.",
        "Screen reflections": "Trace up to 90 m against visible surfaces. Check the "
            "water below the lighthouse and cutter. Misses retain the sky.",
        "Resolve": "Add the screen reflections. Reproject previous HDR color along the "
            "motion vectors and reject hidden surfaces.",
        "Lamps": "Warm light spills out onto the lantern gallery. The porch light "
            "tests each surface against the nearest blocker in the direction from the "
            "door.",
        "Lamps in each cell": "Find which of the two lamps reach each cell of the view.",
        "Lamp shadow 1 visibility": "Cull casters around the keeper’s door for all six "
            "directions.",
        "Atmosphere": "Integrate molecular and aerosol scattering by view elevation "
            "and angle from the sun. Water reflects the same sky.",
        "Fog scattering": "Sunlight and sky enter a layer of mist over the water. The "
            "sun map shadows the mist behind cliffs and the lighthouse. The beacon "
            "lights it within six metres of the lantern, and the porch light where its "
            "shadow maps show a clear path.",
        "Volumetric fog": "Follow each view ray to the visible surface or 105 m. "
            "Compare the mist at water level with the view from the lantern.",
        "Lighting": "Directional light, reflected sky and coastal haze in linear HDR.",
        "Tone mapping": "Mix light scattered by the lens before filmic exposure and "
            "display encoding.",
    };
    for tile in range(1, 10) {
        notes[f"Page {tile} visibility"] = "Test shadow casters against one page of "
            "the light volume, including a border for filtering.";
        notes[f"Shadow page {tile}"] = "One of nine resident pages in a 16,384 × "
            "16,384 virtual sun map. The window follows the camera.";
    }
    for axis in ["+X", "-X", "+Y", "-Y", "+Z", "-Z"] {
        notes[f"Lamp shadow 1 {axis}"] = f"Record the depth of surfaces seen from the "
            f"porch light facing {axis}.";
    }
    if DEPTH_CULLING {
        notes["Frustum visibility"] = notes["Camera visibility"];
        notes["Occluder depth"] = "Draw opaque surfaces at the current pose before "
            "shading them.";
        notes["Camera visibility"] = "Skip a meshlet when its entire projected sphere "
            "is behind opaque surfaces. Inspect Frustum visibility for the candidates.";
        for level in range(1, 8) {
            span = 1 << level;
            notes[f"Depth {span}x"] = f"Farthest surface in each {span} × {span} "
                f"region. Uncovered pixels keep the region open.";
        }
    }
    for span in [4, 16, 64] {
        notes[f"Fog integration {span}"] = f"Accumulate scattered light and opacity "
            f"from front to back over {span} depth slices.";
    }
    for level in range(4) {
        divisor = 2 << level;
        notes[f"Bloom {divisor}x"] = f"Filter linear HDR radiance at 1/{divisor} "
            f"resolution for lens bloom.";
    }
    return notes;
}

impl Flight.direction(notes: dict[str, str], task: str) -> str {
    (name, _, step) = task.partition(": ");
    steps = {
        "previous positions": "Keep the last vertex positions for motion vectors.",
        "leaves": "Count the visible clusters in groups of 128.",
        "branches": "Add the counts up 128 groups at a time.",
        "amount": "Write how many clusters the indirect draw covers.",
        "list": "List the visible clusters in order.",
    };
    return f"{notes[name]} {steps[step]}" if step else notes[name];
}

impl Flight.state(view: Inspector) -> dict[str, any] {
    notes = self.directions();
    packet: dict[str, any] = {
        "name": "Greywake",
        "world": "Beacon Sound",
        "items": [
            view.gpu.pipeline(
                task, "impl/beacon.coast.impl.jac", self.direction(notes, task.name)
            )
            for task in view.gpu.passes
        ]
            + [gate.item() for gate in self.race.course]
            + self.assets,
        "commands": self.commands(),
        "camera": self.pose(),
        "cameras": [
            "Free",
            "Approach",
            "Beacon",
            "Channel",
            "Cockpit",
            "Dolly",
            "Cutter",
        ],
        "layer": "Lit",
        "layers": ["Lit"],
        "tracks": self.tour.tracks(),
        "events": self.race.hits,
        "path": self.race.path(),
        "scenario": "Fly the channel",
        "tick": self.race.tape.tick,
        "recorded": len(self.race.tape.frames),
        "time": self.moment(),
        "length": self.tour.end(),
        "mode": self.race.mode,
        "fps": self.race.clock.hz,
        "target": self.race.objective(),
        "rules": "impl/beacon.impl.jac",
        "selection": self.selected,
        "scene": self.yard.editor.state(),
    };
    patrol = self.patrol;
    seconds = self.position() / self.race.clock.hz;
    rig = joint_state(
        patrol.rig,
        patrol.local_pose(seconds),
        "Sail trim",
        seconds % patrol.trim.duration,
        patrol.trim.duration,
    );
    items: list[dict[str, any]] = packet["items"];
    for item in items {
        if item["id"] == "Buoy" {
            item["motion"] = self.buoy.sample(
                self.position(), self.race.clock.hz
            ).inspect();
        }
        if item["id"] in ["Windward", "Sailboat"] {
            item["rig"] = rig;
        }
    }
    trees = self.trees;
    duel = self.duel;
    if duel is not None {
        packet["network"] = duel.info(self.race);
        packet["tracks"] = [];
        packet.pop("scene");
        packet["cameras"] = [
            "Free",
            "Approach",
            "Beacon",
            "Channel",
            "Cockpit",
            "Cutter",
        ];
        packet["scenario"] = "";
        packet["target"] = duel.target(self.race);
    }
    if self.take {
        self.take = False;
        self.draw(view.gpu, present=False);
        packet["capture"] = view.image();
        packet["inputs"] = self.race.tape.frames;
    }
    request: any = self.comparison;
    self.comparison = None;
    if request is not None and request["size"] == [view.gpu.width, view.gpu.height] {
        other = Flight(
            yard=self.yard,
            patrol=self.patrol,
            rival_radius=self.rival_radius,
            trees=self.trees,
            rocks=self.rocks,
            canopy=self.canopy,
            groves=self.groves,
            woodland=self.woodland,
            objects=self.objects,
        );
        other.buoy = self.buoy;
        other.load(request["inputs"], int(request["tick"]));
        other.tour.origin = float(request["camera"]["sequence"]);
        other.command("pose", request["camera"]);
        other.draw(view.gpu, present=False);
        self.history.reset();
        packet["matched"] = {
            "tick": other.race.tape.tick,
            "capture": view.image(),
            "triangles": view.stats()["triangles"],
            "target": other.race.objective(),
        };
        if trees is not None {
            trees.update(self.objects, self.eye(), True);
        }
        self.focus_rock(True);
    }
    if trees is not None {
        packet["pages"] = trees.stats();
    }
    hidden = self.omitted(view.gpu.height);
    rock = self.rocks;
    for item in self.assets {
        name = str(item["name"]);
        if name == "Headland" and rock is not None {
            item["texturePages"] = rock.stats();
        } elif name in self.woodland {
            item["residency"] = "Individual groves" if name in hidden else "Combined";
        } elif name in self.groves {
            if name in hidden {
                item["residency"] = "In canopy";
            } elif trees is not None {
                item["residency"] = "Resident"
                    if name in trees.resident
                    else ("Loading" if name in trees.stream.jobs else "Proxy only");
            } else {
                item["residency"] = "Resident";
            }
        }
    }
    return packet;
}

impl Flight.pose -> dict[str, any] {
    label = self.mode;
    c = self.camera;
    if self.finder.engaged() {
        c = self.eye();
        label = "Free";
    }
    if label in ["Approach", "Beacon", "Channel"] {
        original = preset(label);
        if c.x != original.x
            or c.y != original.y
            or c.z != original.z
            or c.yaw != original.yaw
            or c.pitch != original.pitch
            or c.fov != original.fov
        {
            label = "Free";
        }
    }
    return {
        "mode": label,
        "sequence": self.tour.position(self.race.clock.hz),
        "x": c.x,
        "y": c.y,
        "z": c.z,
        "yaw": c.yaw,
        "pitch": c.pitch,
        "roll": 0.0,
        "zoom": 1.0 / c.fov,
    };
}

impl options(args: list[str]) -> Options {
    parser = argparse.ArgumentParser(
        prog="beacon", description="Fly or render Beacon Sound", allow_abbrev=False
    );
    action = parser.add_mutually_exclusive_group();
    action.add_argument(
        "--cook", metavar="PACK", help="cook the coastal meshes without rendering"
    );
    action.add_argument(
        "--capture", metavar="PREFIX", help="export the three starting views"
    );
    action.add_argument(
        "--sequence",
        nargs=4,
        metavar=("PREFIX", "FIRST", "LAST", "STEP"),
        help="export an inclusive range of tour frames",
    );
    action.add_argument(
        "--host",
        nargs=2,
        metavar=("ADDRESS", "PORT"),
        help="host a two-player race without a window",
    );
    action.add_argument(
        "--join", metavar="URL", help="join a two-player race at a ws:// address"
    );
    parser.add_argument(
        "--pilot", action="store_true", help="fly the joined course automatically"
    );
    parser.add_argument(
        "--width", type=int, default=1280, help="render width in pixels"
    );
    parser.add_argument(
        "--height", type=int, default=720, help="render height in pixels"
    );
    parser.add_argument("--assets", metavar="PACK", help="load the cooked meshes");
    parser.add_argument(
        "--mute", action="store_true", help="run without an audio device"
    );
    flags: any = parser.parse_args(args);
    if flags.cook is not None and flags.assets is not None {
        parser.error("--cook and --assets cannot be combined");
    }
    if flags.assets == "" or flags.capture == "" or flags.cook == "" {
        parser.error("expected a nonempty path");
    }
    result = Options(
        width=int(flags.width),
        height=int(flags.height),
        assets=str(flags.assets or ""),
        mute=bool(flags.mute),
        cook_path=str(flags.cook or ""),
        capture=str(flags.capture or ""),
    );
    if not 1 <= result.width <= 2147483647 or not 1 <= result.height <= 2147483647 {
        parser.error("expected positive 32-bit dimensions");
    }
    if flags.pilot and flags.join is None {
        parser.error("--pilot requires --join");
    }
    if flags.join is not None {
        result.join = str(flags.join);
        result.pilot = bool(flags.pilot);
        if not result.join.startswith(("ws://", "wss://")) {
            parser.error("expected a race address such as ws://127.0.0.1:49060");
        }
    }
    if flags.host is not None {
        endpoint: any = flags.host;
        result.host = str(endpoint[0]);
        try {
            result.port = int(endpoint[1]);
        } except (OverflowError, ValueError) {
            parser.error("expected an integer port");
        }
        if not result.host or not 0 <= result.port <= 65535 {
            parser.error("expected an address and a valid port");
        }
        if result.assets {
            parser.error("the race server does not load meshes");
        }
    }
    if flags.sequence is not None {
        result.sequence = str(flags.sequence[0]);
        try {
            result.first = int(flags.sequence[1]);
            result.last_tick = int(flags.sequence[2]);
            result.stride = int(flags.sequence[3]);
        } except (ValueError, OverflowError) {
            parser.error("expected integer ticks and a step");
        }
        end = Tour().end();
        if not result.sequence
            or not 0 <= result.first <= result.last_tick <= end
            or result.stride < 1
        {
            parser.error(
                f"expected a prefix, ticks from 0 through {end} and a positive step"
            );
        }
    }
    return result;
}

impl export_frames(flags: Options) {
    gpu = FrameGraph(flags.width, flags.height);
    flight = Flight();
    try {
        flight.stock(flags.assets);
        flight.install(gpu);
        if flags.sequence {
            prefix = flags.sequence;
            for tick in range(flags.first, flags.last_tick + 1, flags.stride) {
                flight.cue(tick, False);
                flight.draw(gpu, present=False);
                with open(prefix + str(tick).zfill(4) + ".png", "wb") as frame {
                    frame.write(gpu.png());
                }
            }
            return;
        }
        if flags.capture {
            path = flags.capture;
            for name in ["Approach", "Beacon", "Channel"] {
                flight.command("camera", name);
                flight.draw(gpu, present=False);
                if DEPTH_CULLING {
                    print(
                        f"{name} clusters {gpu.drawn("Occluder depth")} to "
                        f"{gpu.drawn("Geometry")}",
                    );
                }
                with open(path + name + ".png", "wb") as out {
                    out.write(gpu.png());
                }
            }
            print(gpu.adapter, gpu.allocated(), gpu.timings());
            return;
        }
    } finally {
        if flight.trees is not None {
            flight.trees.close();
        }
        gpu.close();
    }
}

impl run {
    flags = options(sys.argv[1:]);
    if flags.host {
        host(flags.host, flags.port);
        return;
    }
    if flags.cook_path {
        bake(flags.cook_path);
        return;
    }
    if flags.capture or flags.sequence {
        export_frames(flags);
        return;
    }
    view = Inspector(
        flags.width,
        flags.height,
        "Greywake   •   Drag to look    WASD Fly    Q E Height    Space Pause    R "
        "Reset",
    );
    gpu = view.gpu;
    flight = Flight(finder=view.finder);
    try {
        if flags.join {
            flight.duel = Duel(Prediction(flight.race.tape), flags.pilot);
            flight.mode = "Cockpit";
            flight.race.mode = "Lobby";
            flight.follow();
        }
        flight.stock(flags.assets);
        flight.install(gpu);
        def state -> dict[str, any] {
            return flight.state(view);
        }
        def command(op: str, value: any) {
            flight.command(op, value);
        }
        if not flags.mute {
            flight.bell = flight.audio.load(BELL);
            if not flight.audio.listen() {
                print(
                    "Audio device unavailable. Checkpoint sounds disabled.",
                    file=sys.stderr,
                );
            }
        }
        duel = flight.duel;
        if duel is not None {
            duel.wire = connect(flags.join);
            duel.heard = time.monotonic_ns();
        }
        last = time.perf_counter_ns();
        while gpu.poll() and not gpu.key("Escape") {
            now = time.perf_counter_ns();
            if not view.poll((now - last) / 1000000000, state, command) {
                break;
            }
            flight.update(gpu, now - last);
            flight.finder.look(flight.camera, (now - last) / 1000000000);
            last = now;
            flight.draw(gpu);
        }
        gpu.finish();
    } finally {
        if flight.duel is not None {
            flight.duel.close();
        }
        if flight.trees is not None {
            flight.trees.close();
        }
        flight.audio.close();
        view.close();
        gpu.close();
    }
}
