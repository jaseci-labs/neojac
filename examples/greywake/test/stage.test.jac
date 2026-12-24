test "bounds mode emits twelve world-space edges for a selected group" {
    state = Stage();
    state.prepare(Course());
    assert len(state.outline()) == 72;
}

test "the wire view and solid view reference the same terrain triangles" {
    state = Stage();
    state.prepare(Course());
    solid = state.layers();
    state.layer = "Wireframe";
    wire = state.layers();
    assert wire["Contours"] == 2 * solid["Islands"] and wire["Islands"] == 0;
}

test "the gull inspector reports the parent of each wing tip" {
    state = Stage();
    state.prepare(Course());
    gull = [item for item in state.describe() if item["id"] == "gull"][0];
    assert [int(joint["parent"]) for joint in gull["rig"]["joints"]] == [-1, 0, -1, 2];
}

test "the inlet occludes submerged terrain when picking from above" {
    state = Stage(view="Map");
    trip = Course();
    state.prepare(trip);
    state.update(trip, 1.6);
    state.select_at(0.0, 0.0);
    assert state.chosen == "sea";
}

test "selecting a draw pass exits object isolation and clears the bounds" {
    state = Stage(isolated=True);
    state.prepare(Course());
    state.choose("Contours");
    assert not state.isolated and not state.outline();
    assert not state.valid_selection("Contours", True);
    state.choose("light");
    assert len(state.outline()) == 72;
}
