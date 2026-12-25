impl Stage.prepare(trip: Course) {
    self.models.create(trip);
    for part in self.models.parts {
        if part.group == part.id and part.kind != "Opponent" {
            self.items.append(part.id);
        }
    }
    self.land.focus(0.0, 0.0);
}

impl Stage.layers -> dict[str, int] {
    wire = self.layer == "Wireframe";
    grid = wire or self.layer == "Streaming";
    rim = not self.isolated or self.chosen == "rim";
    sea = not self.isolated or self.chosen == "sea";
    scene = self.models;
    return {
        "Harbor": 0 if wire else scene.opaque,
        "Edges": 2 * scene.opaque if wire else 0,
        "Inlet": 168 * 168 * 6 if sea else 0,
        "Islands": self.land.indices if rim and not grid else 0,
        "Contours": 2 * self.land.indices if rim and grid else 0,
        "Beam": scene.beam if not self.isolated or self.chosen == "light" else 0,
        "Fleet": scene.count - scene.opaque - scene.beam
            if not self.isolated
                and any([p.active for p in scene.parts if p.kind == "Opponent"])
            else 0,
    };
}

impl Stage.update(trip: Course, aspect: float) -> dict[str, float] {
    self.track(trip, aspect);
    self.land.focus(self.eye.x, self.eye.z);
    self.models.draw(trip, self.ticks / 60, self.chosen if self.isolated else "");
    cell = self.land.cells[self.land.center];
    values = self.projection();
    values["sea_x"] = float(cell.x * SPAN);
    values["sea_z"] = float(cell.z * SPAN);
    values["streaming"] = 1.0 if self.layer == "Streaming" else 0.0;
    values["bounds"] = 1.0 if self.layer == "Bounds" else 0.0;
    return values;
}

impl Stage.bounds -> list[float] {
    center = self.land.cells[self.land.center];
    x = center.x * SPAN;
    z = center.z * SPAN;
    if self.chosen == "sea" {
        return [x - 210.0, -0.112, z - 210.0, x + 210.0, 0.112, z + 210.0];
    }
    if self.chosen == "rim" {
        half = SPAN * 4.5;
        low = min([min(c.samples) for c in self.land.cells.values()]);
        high = max([max(c.samples) for c in self.land.cells.values()]);
        return [x - half, low, z - half, x + half, high, z + half];
    }
    return self.models.bounds(self.chosen);
}

impl Stage.valid_selection(id: str, isolated: bool) -> bool {
    return id in self.items or (not isolated and id in self.passes);
}

impl Stage.choose(id: str) {
    if self.valid_selection(id, False) {
        self.chosen = id;
        if id in self.passes {
            self.isolated = False;
        }
    }
}

impl Stage.outline -> list[float] {
    if self.chosen in self.passes {
        return [];
    }
    bound = self.bounds();
    data: list[float] = [];
    for axis in range(3) {
        for corner in range(8) {
            if not (corner & (1 << axis)) {
                for end in [corner, corner + (1 << axis)] {
                    for k in range(3) {
                        data.append(bound[k + 3 * ((end >> k) & 1)]);
                    }
                }
            }
        }
    }
    return data;
}

impl Stage.frame_item {
    if self.chosen in self.passes {
        return;
    }
    box = self.bounds();
    self.aim.move((box[0] + box[3]) / 2, (box[1] + box[4]) / 2, (box[2] + box[5]) / 2);
    diagonal = math.sqrt(sum([(box[k + 3] - box[k]) ** 2 for k in range(3)]));
    self.radius = max(3.5, min(80.0, diagonal * 1.55));
    self.pitch = 0.24;
    self.view = "Orbit";
}

impl Stage.select_at(x: float, y: float) {
    direction = self.ray(x, y);
    (hit, nearest) = self.models.pick(self.eye, direction);
    if not self.isolated or self.chosen == "rim" {
        for cell in self.land.cells.values() {
            dist = trace(
                cell.rows(),
                [i - cell.first for i in cell.faces()],
                self.eye,
                direction,
                nearest,
            );
            if dist < nearest {
                hit = "rim";
                nearest = dist;
            }
        }
    }
    if not self.isolated or self.chosen == "sea" {
        center = self.land.cells[self.land.center];
        sea: list[float] = [];
        faces: list[int] = [];
        seconds = self.ticks / 60;
        for i in range(169) {
            px = center.x * SPAN + (i - 84) * 2.5;
            for j in range(169) {
                pz = center.z * SPAN + (j - 84) * 2.5;
                py = 0.06 * math.sin(-2 * pz + seconds * 1.6 + px * 0.62)
                    + 0.052 * math.cos(px * 1.34 + seconds);
                sea.extend([px, py, pz, 0.0]);
                if i and j {
                    k = 169 * i + j;
                    faces.extend([k - 170, k - 169, k, k, k - 1, k - 170]);
                }
            }
        }
        if trace(sea, faces, self.eye, direction, nearest) < nearest {
            hit = "sea";
        }
    }
    if hit in self.items {
        self.choose(hit);
    }
}

impl Stage.describe -> list[any] {
    result: list[any] = [];
    for id in self.items {
        if id in ["sea", "rim"] {
            sea = id == "sea";
            cell = self.land.cells[self.land.center];
            result.append({
                "id": id,
                "name": "Inlet" if sea else "Outer islands",
                "kind": "Water" if sea else "Landscape",
                "region": "Channel" if sea else "Horizon",
                "behavior": "Wind waves and the setting sun reflect across the inlet."
                    if sea
                    else "The archipelago streams around the camera at three levels of "
                        "detail.",
                "position": [cell.x * SPAN, 0, cell.z * SPAN],
                "triangles": 168 * 168 * 2 if sea else self.land.indices // 3,
                "materials": ["#33657c" if sea else "#273f52"],
                "buffers": 169 * 169 * 8 + 168 * 168 * 24
                    if sea
                    else self.land.vertices * 16 + self.land.indices * 12,
                "finishes": [{"type": "Wave reflection" if sea else "Coastal rock"}],
                "rig": None,
                "file": "impl/seascape.impl.jac" if sea else "impl/terrain.impl.jac",
            });
            continue;
        }
        part = self.models.by_id[id];
        count = 0;
        storage = 0;
        palette: list[str] = [];
        for child in self.models.parts {
            if child.group == id {
                count += len(child.vertices) // 12;
                storage += len(child.vertices) * 12 + 64;
                for label in child.palette {
                    if label not in palette {
                        palette.append(label);
                    }
                }
            }
        }
        rig: any = None;
        if id == "gull" {
            joints: list[any] = [];
            for side in [-1, 1] {
                for tip in [False, True] {
                    angle = side * (self.models.wrist if tip else self.models.arm);
                    joints.append({
                        "name": ("Left" if side < 0 else "Right")
                            + ("Tip" if tip else ""),
                        "parent": len(joints) - 1 if tip else -1,
                        "position": [side * 0.42 if tip else 0.0, 0.0, 0.0],
                        "rotation": [
                            0.0,
                            0.0,
                            math.sin(angle / 2),
                            math.cos(angle / 2),
                        ],
                    });
                }
            }
            rig = {
                "clip": "Wingbeat",
                "time": (self.ticks % 120) / 60,
                "duration": 2.0,
                "joints": joints,
            };
        }
        result.append({
            "id": id,
            "name": part.name,
            "kind": part.kind,
            "region": part.region,
            "behavior": part.behavior,
            "position": part.position.xyz(),
            "triangles": count,
            "materials": palette,
            "buffers": storage,
            "finishes": [{"type": "Flat shaded"} for label in palette],
            "rig": rig,
            "file": "impl/model.set.impl.jac",
        });
    }
    return result;
}

impl Stage.overview(
    p: Course, mode: str, recorded: int, pipelines: list[any]
) -> dict[str, any] {
    return {
        "name": "Greywake",
        "world": "North Reach",
        "selection": self.chosen,
        "items": self.describe() + pipelines,
        "mode": mode,
        "camera": self.pose(),
        "layer": self.layer,
        "isolated": self.isolated,
        "target": p.target(),
        "tick": p.tick,
        "recorded": recorded,
        "fps": 60,
        "time": self.ticks,
        "length": 960,
        "events": p.hits,
        "path": [
            {
                "name": gate.name,
                "id": f"mark{i}",
                "tick": p.hits[i] if i < p.lit else -1,
                "current": i == p.lit,
            }
            for (i, gate) in enumerate(p.route)
        ],
        "tracks": [
            {"name": "Beacon sweep", "id": "light", "start": 0, "end": 960},
            {"name": "Dolly in", "id": "light", "start": 0, "end": 480},
            {"name": "Arc to dock", "id": "mark3", "start": 480, "end": 960},
            {"name": "Harbor bell", "id": "mark3", "start": 480, "end": 570},
            {"name": "Wingbeat", "id": "gull", "start": 0, "end": 960},
            {"name": "Wind waves", "id": "sea", "start": 0, "end": 960},
        ],
        "cameras": ["Orbit", "Map", "Player", "Fly", "Dolly"],
        "layers": ["Lit", "Bounds", "Wireframe", "Physics", "Streaming"],
        "streaming": self.land.streaming(),
    };
}
