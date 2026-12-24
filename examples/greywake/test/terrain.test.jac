test "the harbor uses the entire tile pool once even at negative coordinates" {
    land = TerrainWindow();
    land.focus(-319.0, -178.0);
    assert sorted([cell.slot for cell in land.cells.values()]) == list(range(81));
}

test "the harbor keeps a fine central square and two coarser rings" {
    land = TerrainWindow();
    land.focus(0.0, 0.0);
    assert [
        len([cell for cell in land.cells.values() if cell.steps == steps])
        for steps in [32, 16, 8]
    ] == [9, 16, 56];
}

test "travel inside a cell leaves the tile mesh pool alone" {
    land = TerrainWindow();
    land.focus(0.0, 0.0);
    assert not land.focus(15.9, -16.0);
    assert not land.evicted and not land.entered;
}

test "one cell of travel replaces one column and the two detail boundaries" {
    land = TerrainWindow();
    land.focus(0.0, 0.0);
    held = land.cells["0/0"];
    land.focus(16.0, 0.0);
    assert land.cells["0/0"] is held;
    assert len(land.entered) == 9 + 2 * 3 + 2 * 5;
    assert sorted([c.slot for c in land.evicted])
        == sorted([c.slot for c in land.entered]);
}

test "a camera jump replaces every tile exactly once" {
    land = TerrainWindow();
    land.focus(0.0, 0.0);
    land.focus(-640.0, 640.0);
    assert len(land.entered) == len(land.evicted) == len(land.cells) == 81;
}

test "fine and medium coastline edges interpolate the adjoining coarse mesh" {
    coarse = ground(-3, 2, 8);
    for steps in [16, 32] {
        right = ground(-2, 2, steps);
        below = ground(-3, 3, steps);
        for i in range(steps) {
            j = i * 8 // steps;
            t = i * 8 / steps - j;
            east = (1 - t) * coarse[72 + j] + t * coarse[73 + j];
            south = (1 - t) * coarse[9 * j + 8] + t * coarse[9 * j + 17];
            assert abs(right[i] - east) < 1e-9;
            assert abs(below[i * (steps + 1)] - south) < 1e-9;
        }
    }
}

test "a streamed grid keeps the same index buffer through moves and teleports" {
    land = TerrainWindow();
    land.focus(0.0, 0.0);
    layout = {c.slot: c.faces() for c in land.cells.values()};
    assert max([max(faces) for faces in layout.values()]) == land.vertices - 1;
    for x in [32.0, -96.0, 1024.0] {
        land.focus(x, 0.0);
        for c in land.entered {
            assert c.faces() == layout[c.slot];
        }
    }
}

test "streamed vertex heights match the collision samples" {
    land = TerrainWindow();
    land.focus(-128.0, 64.0);
    for c in land.entered {
        rows = c.rows();
        assert rows[1::4] == ground(c.x, c.z, c.steps);
    }
}
