impl upload(
    slot: int,
    x: int,
    y: int,
    width: int,
    height: int,
    rgba: bytes,
    level: int,
    plane: int,
) {
    write_rock(
        i32(slot),
        i32(x),
        i32(y),
        i32(width),
        i32(height),
        i32(__bytes_data(rgba)),
        i32(level),
        i32(plane),
    );
}

impl focus_rock(x: float, z: float, reset: bool, settle: bool) {
    rock = surface;
    if rock is None or reset {
        root_tile = stone_tile(ROCK_GRID.levels() - 1, 0, 0);
        texture = VirtualTexture(upload, 10, ROCK_GRID, root_tile);
        rock = Clipmap(texture, stone_tile, 2);
        surface = rock;
    }
    rock.update(x / ROCK_SPAN + 0.5, z / ROCK_SPAN + 0.5, settle);
    stats = rock.stats();
    count_rock(
        i32(stats["resolution"]),
        i32(stats["size"]),
        i32(stats["capacity"]),
        i32(stats["resident"]),
        i32(stats["pending"]),
        i32(stats["loaded"]),
        i32(stats["evicted"]),
    );
}
