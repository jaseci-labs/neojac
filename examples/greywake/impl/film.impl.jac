impl crossing -> File {
    return tour.serve();
}

impl direct_scene(op: str, value: str) -> Cue | None {
    return stage.command(op, value);
}

impl anchored(scene: Scene) -> str {
    shipped = beacon_yard();
    asked = Yard(scene.rows());
    if asked.marker() != shipped.marker() or asked.rope() != shipped.rope() {
        return "the browser plays the marker's recorded motion. Move it in the native "
            "flight";
    }
    return "";
}

impl set_stage -> Backstage {
    objects = hoop_stock();
    yard.dress(objects);
    yard.editor.checks.append(anchored);
    return Backstage(yard.editor, objects, yard.refresh, yard.notes);
}
