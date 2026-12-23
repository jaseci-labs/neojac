impl cook -> bytes {
    art = Art();
    plan = WebGraph(art.sky.width, art.sky.height);
    art.layer.install(plan);
    def store(name: str) {
        plan.tracks[name] = art.sky.points;
        plan.tracks[name + ".colors"] = art.sky.colors;
        art.sky.points = [];
        art.sky.colors = [];
    }
    art.background();
    store("sky");
    art.star(0.0, 0.0);
    store("star");
    art.paddle(0.0);
    store("paddle");
    art.label("STREAK ", 16.0);
    store("label");
    spacing: dict[str, float] = {};
    for text in ["STREAK "] + [str(i) for i in range(10)] {
        (width, _) = art.font.measure(text, 2.0);
        spacing[text] = width + art.font.tracking * 2.0;
        if text != "STREAK " {
            art.label(text, 16.0);
            store(text);
        }
    }
    clock = Clock();
    return plan.pack({"spacing": spacing, "hz": clock.hz, "limit": clock.limit});
}

impl scene -> File {
    return board.serve();
}
