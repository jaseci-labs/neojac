impl cook -> bytes {
    stage = Stage();
    plan = WebGraph(960, 600, depth=True);
    stage.install(plan);
    hud = RectBatch();
    stage.crosshair(hud, plan.width, plan.height);
    plan.tracks["reticle"] = hud.data;
    spacing: dict[str, float] = {};
    for label in ["SCORE ", " FPS"] + [str(i) for i in range(10)] {
        (width, _) = stage.font.measure(label, 2.0);
        spacing[label] = width + stage.font.tracking * 2.0;
        for (row, color, y) in [
            ("score", 0xffffffff, 34.0),
            ("rate", 0x78c8ffff, 12.0),
        ] {
            if (row == "score" and label == " FPS")
                or (row == "rate" and label == "SCORE ")
            {
                continue;
            }
            glyph = RectBatch();
            stage.font.draw(glyph, label, 12.0, y, color, 2.0);
            plan.tracks[row + label] = glyph.data;
        }
    }
    clock = Clock();
    return plan.pack({
        "projection": stage.eye.projection(plan.width, plan.height),
        "grid": stage.grid_lines,
        "spacing": spacing,
        "hz": clock.hz,
        "limit": clock.limit,
    });
}

impl scene -> File {
    return board.serve();
}
