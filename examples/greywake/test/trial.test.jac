test "the pilot reaches the four marks and the dock in order" {
    trip = Trial();
    for i in range(400) {
        trip.input(trip.pilot());
    }
    assert trip.hits == [86, 172, 272, 351], str(trip.hits);
}

test "restoring the last checkpoint reproduces the finish pose exactly" {
    trip = Trial();
    past: list[int] = [];
    for i in range(351) {
        past.append(trip.pilot());
        trip.input(past[-1]);
    }
    held = trip.boat().inspect();
    trip.seek(300, past);
    assert trip.tick == 300 and len(trip.hits) == 3;
    trip.seek(351, past);
    assert held == trip.boat().inspect();
}

test "a straight run strikes the drifting cargo" {
    trip = Trial();
    for i in range(240) {
        trip.input(3);
    }
    assert any([c.other == "freight" for c in trip.contacts]);
}

test "branching before a checkpoint discards its solver state" {
    trip = Trial();
    past: list[int] = [];
    for i in range(300) {
        past.append(trip.pilot());
        trip.input(past[-1]);
    }
    trip.seek(15, past);
    trip.fork();
    past = past[:15];
    for i in range(295) {
        past.append(-3);
        trip.input(-3);
    }
    held = trip.boat().inspect();
    trip.seek(310, past);
    assert held == trip.boat().inspect();
}

test "the physics view supplies complete world-space line segments" {
    trip = Trial();
    trip.input(3);
    lines = trip.lines(60000);
    assert 0 < len(lines) <= 60000 and len(lines) % 6 == 0;
}

test "the rocks at the harbor's edge stop a launch" {
    trip = Trial();
    trip.space.place(trip.hull, Transform(y=0.2, z=43.0));
    trip.space.velocity(trip.hull, (0.0, 0.0, 12.0));
    for i in range(300) {
        trip.input(-3);
    }
    assert trip.z < 60.0 and any([c.other == "rim" for c in trip.contacts]), str(
        trip.z
    );
}
