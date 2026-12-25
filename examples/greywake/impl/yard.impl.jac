impl Gate.verify with Inspect entry {
    (width, height, _) = visitor.entity.size;
    if width != height {
        visitor.flag("size", "needs one width and height for a round gate");
    }
    if not 0.1 <= self.pitch <= 8.0 {
        visitor.flag("Gate.pitch", "goes from 0.1 to 8");
    }
    if visitor.scene.part(visitor.entity.id, "Model") is None {
        visitor.flag("Gate", "needs a Model to show where it is");
    }
}

impl Moored.verify with Inspect entry {
    if not 0.5 <= self.rope <= 20.0 {
        visitor.flag("Moored.rope", "goes from 0.5 to 20 metres");
    }
}

impl race_problem(scene: Scene) -> str {
    gates = 0;
    markers = 0;
    for id in scene.entities {
        gates += int(scene.part(id, "Gate") is not None);
        markers += int(scene.part(id, "Moored") is not None);
    }
    if not 1 <= gates <= MOST_GATES {
        return f"the race flies 1 to {MOST_GATES} gates, and the scene has {gates}";
    }
    if markers != 1 {
        return f"the water holds one moored marker, and the scene has {markers}";
    }
    return "";
}

impl Yard.init(rows: list[Row], shells: dict[str, list[float]] = {}) {
    self.scene = Scene([schema[Model](), schema[Gate](), schema[Moored]()], rows);
    problem = race_problem(self.scene);
    if problem {
        raise ValueError(problem);
    }
    self.layout = Layout(self.scene);
    self.refresh();
    self.editor = Editor(
        self.scene, "scenes/beacon.scene", [race_problem], self.layout, shells
    );
}

impl Yard.course -> list[Hoop] {
    out: list[Hoop] = [];
    for id in self.layout.ids {
        part = self.scene.part(id, "Gate");
        e = self.scene.find(id);
        if not isinstance(part, Gate) or e is None {
            continue;
        }
        m = self.layout.matrix(id);
        width = math.sqrt(m[0] * m[0] + m[4] * m[4] + m[8] * m[8]);
        depth = math.sqrt(m[2] * m[2] + m[6] * m[6] + m[10] * m[10]);
        out.append(
            Hoop(
                id,
                e.name,
                m[3],
                m[7],
                m[11],
                HOOP_RADIUS * width,
                (m[2] / depth, m[6] / depth, m[10] / depth),
                part.pitch,
            ),
        );
    }
    return out;
}

impl Yard.refresh {
    if self.cast is None {
        self.layout.update();
    } else {
        self.cast.sync();
    }
}

impl Yard.light(cleared: int) {
    cast = self.cast;
    if cast is None {
        return;
    }
    order = 0;
    for id in self.layout.ids {
        if self.scene.part(id, "Gate") is None {
            continue;
        }
        if cast.drawn.get(id) == HOOP_MESH {
            cast.objects.wear(
                id,
                HOOP_PASSED
                    if order < cleared
                    else (HOOP_NEXT if order == cleared else HOOP_MESH),
            );
        }
        order += 1;
    }
}

impl Yard.moored -> str {
    for id in self.scene.entities {
        if self.scene.part(id, "Moored") is not None {
            return id;
        }
    }
    raise ValueError("the scene has no moored marker");
}

impl Yard.marker -> tuple[float, float, float] {
    m = self.layout.matrix(self.moored());
    return (m[3], m[7], m[11]);
}

impl Yard.rope -> float {
    part = self.scene.part(self.moored(), "Moored");
    return part.rope if isinstance(part, Moored) else 0.0;
}

impl Yard.dress(objects: Objects) {
    cast = Cast(self.scene, self.layout, objects);
    self.cast = cast;
    self.editor.checks.append(cast.known);
    self.refresh();
}
