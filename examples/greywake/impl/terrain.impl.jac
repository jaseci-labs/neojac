impl cell_at(v: float) -> int {
    return int(math.floor(v / SPAN + 0.5));
}

impl cell_id(x: int, z: int) -> str {
    return f"{x}/{z}";
}

impl height(x: float, z: float) -> float {
    r = math.hypot(x, z);
    if r <= 42 {
        return -5.0;
    }
    outer = min(1.0, (r - 42) / 13);
    shore = 5.0
        + 7.5 * math.sin(0.089 * x + 0.031 * z)
        + 6.5 * math.cos(0.079 * z - 0.043 * x)
        + 3.2 * math.sin(x * 0.254 + z * 0.159)
        + 1.9 * math.cos(x * 0.38 - z * 0.25)
        + 0.65 * math.sin(z * 0.64 + x * 0.79);
    inlet = min(1.0, abs(x + 0.29 * abs(z) + 6 * math.sin(z * 0.08)) / 24);
    return -5.0 + outer * (shore * inlet + 4.0);
}

impl ground(cx: int, cz: int, steps: int) -> list[float] {
    if steps not in [COARSE, 2 * COARSE, FINE] {
        raise ValueError("expected 8, 16 or 32 steps per cell");
    }
    points = [0.0] * ((steps + 1) * (steps + 1));
    ox = (cx - 0.5) * SPAN;
    oz = (cz - 0.5) * SPAN;
    stride = steps // COARSE;
    for i in range(steps + 1) {
        for j in range(steps + 1) {
            x = ox + i * SPAN / steps;
            z = oz + j * SPAN / steps;
            value = 0.0;
            if (i == 0 or i == steps) and j % stride {
                fraction = (j % stride) / stride;
                low = z - fraction * SPAN / COARSE;
                value = (1 - fraction) * height(x, low)
                    + fraction * height(x, low + SPAN / COARSE);
            } elif (j == 0 or j == steps) and i % stride {
                fraction = (i % stride) / stride;
                low = x - fraction * SPAN / COARSE;
                value = (1 - fraction) * height(low, z)
                    + fraction * height(low + SPAN / COARSE, z);
            } else {
                value = height(x, z);
            }
            points[i * (steps + 1) + j] = value;
        }
    }
    return points;
}

impl TerrainWindow.focus(x: float, z: float) -> bool {
    cx = cell_at(x);
    cz = cell_at(z);
    center = cell_id(cx, cz);
    self.entered.clear();
    self.evicted.clear();
    if center == self.center {
        return False;
    }
    self.center = center;
    next_cells: dict[str, Cell] = {};
    for i in range(cx - 4, cx + 5) {
        for j in range(cz - 4, cz + 5) {
            band = max(abs(i - cx), abs(j - cz));
            steps = FINE if band <= 1 else (2 * COARSE if band <= 2 else COARSE);
            key = cell_id(i, j);
            if key in self.cells and self.cells[key].steps == steps {
                next_cells[key] = self.cells[key];
            } else {
                cell = Cell(i, j, steps, -1);
                next_cells[key] = cell;
                self.entered.append(cell);
            }
        }
    }
    for (key, old) in self.cells.items() {
        if key not in next_cells or old.steps != next_cells[key].steps {
            self.evicted.append(old);
        }
    }
    free: dict[int, list[Cell]] = {FINE: [], 2 * COARSE: [], COARSE: []};
    for old in self.evicted {
        free[old.steps].append(old);
    }
    for (slot, fresh) in enumerate(self.entered) {
        if self.cells {
            vacant = free[fresh.steps].pop();
            fresh.slot = vacant.slot;
            fresh.first = vacant.first;
        } else {
            fresh.slot = slot;
            fresh.first = self.vertices;
            self.vertices += (fresh.steps + 1) * (fresh.steps + 1);
            self.indices += fresh.steps * fresh.steps * 6;
        }
        fresh.samples = ground(fresh.x, fresh.z, fresh.steps);
    }
    self.cells = next_cells;
    self.loaded += len(self.entered);
    self.discarded += len(self.evicted);
    return True;
}

impl TerrainWindow.streaming -> dict[str, any] {
    return {
        "cell": self.center,
        "span": SPAN,
        "resident": len(self.cells),
        "entered": self.loaded,
        "evicted": self.discarded,
        "levels": [
            {"steps": n, "count": len([c for c in self.cells.values() if c.steps == n])}
            for n in [FINE, 2 * COARSE, COARSE]
        ],
    };
}

impl Cell.rows -> list[float] {
    data: list[float] = [];
    n = self.steps;
    spacing = SPAN / n;
    for i in range(n + 1) {
        for j in range(n + 1) {
            at = i * (n + 1) + j;
            west = max(0, i - 1);
            east = min(n, i + 1);
            north = max(0, j - 1);
            south = min(n, j + 1);
            dx = (self.samples[east * (n + 1) + j] - self.samples[west * (n + 1) + j])
                / ((east - west) * spacing);
            dz = (self.samples[i * (n + 1) + south] - self.samples[i * (n + 1) + north])
                / ((south - north) * spacing);
            light = max(
                0.0, (0.735 * dx + 0.44 + 0.515 * dz) / math.sqrt(1 + dx * dx + dz * dz)
            );
            data.extend([
                (self.x - 0.5) * SPAN + i * spacing,
                self.samples[at],
                (self.z - 0.5) * SPAN + j * spacing,
                n + light,
            ]);
        }
    }
    return data;
}

impl Cell.faces -> list[int] {
    indices: list[int] = [];
    for i in range(self.steps) {
        for j in range(self.steps) {
            a = self.first + i * (self.steps + 1) + j;
            b = a + self.steps + 1;
            indices.extend([a, a + 1, b, b, a + 1, b + 1]);
        }
    }
    return indices;
}
