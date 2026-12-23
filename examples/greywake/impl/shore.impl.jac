impl Harbor.open {
    self.prepare(self.trip);
    file = await harbor_plan();
    response: any = await fetch(file.url());
    if not response.ok {
        raise RuntimeError(f"Scene download failed ({response.status})");
    }
    await self.renderer.open(await response.arrayBuffer());
    document.getElementById("root").append(self.renderer.canvas);
}

impl Harbor.place(part: Part, body: any) {
    p: any = body.translation();
    q: any = body.rotation();
    part.position.move(p.x, p.y, p.z);
    part.orient(q.x, q.y, q.z, q.w);
}

impl Harbor.draw {
    gpu = self.renderer;
    basin = self.trip.basin;
    scene = self.models;
    self.place(scene.by_id["launch"], basin.hull);
    self.place(scene.by_id["freight"], basin.freight);
    values = self.update(self.trip, gpu.canvas.width / gpu.canvas.height);
    for (name, count) in self.layers().items() {
        gpu.set_draw_count(name, count);
    }
    for cell in self.land.entered {
        gpu.patch(1, cell.first, new(window.Float32Array, cell.rows()));
    }
    wings = scene.by_id["wings"];
    gpu.patch(0, wings.first, new(window.Float32Array, wings.vertices));
    gpu.patch(0, scene.count + wings.first, new(window.Float32Array, wings.normals));
    gpu.patch(0, 3 * scene.count, new(window.Float32Array, scene.matrices()));
    lines: any = None;
    if self.layer == "Physics" and not self.isolated {
        lines = basin.space.debugRender().vertices;
    } elif self.layer == "Bounds" {
        lines = new(window.Float32Array, self.outline());
    }
    n = int(lines.length / 3) if lines else 0;
    gpu.set_draw_count("Guides", n);
    if n {
        gpu.patch(3, 0, lines);
    }
    gpu.frame(values);
}
