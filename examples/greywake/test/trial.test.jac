test "the native pilot reaches all four browser splits" {
    trip = Trial();
    trip.start();
    for i in range(400) {
        trip.input(trip.pilot());
    }
    assert trip.hits == [86, 172, 273, 351], str(trip.hits);
}

test "restoring the last checkpoint reproduces the finish pose exactly" {
    trip = Trial();
    trip.start();
    past: list[int] = [];
    for i in range(351) {
        past.append(trip.pilot());
        trip.input(past[-1]);
    }
    position = trip.solver.position(False);
    rotation = trip.solver.orientation(False);
    trip.seek(300, past);
    assert trip.tick == 300 and len(trip.hits) == 3;
    trip.seek(351, past);
    assert position == trip.solver.position(False)
        and rotation == trip.solver.orientation(False);
}

test "a straight run strikes the drifting cargo" {
    trip = Trial();
    trip.start();
    for i in range(240) {
        trip.input(3);
    }
    assert any([c.other == "freight" for c in trip.contacts]);
}

test "branching before a checkpoint discards its solver state" {
    trip = Trial();
    trip.start();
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
    position = trip.solver.position(False);
    trip.seek(310, past);
    assert position == trip.solver.position(False);
}

test "the physics view supplies complete world-space line segments" {
    trip = Trial();
    trip.start();
    trip.input(3);
    lines = trip.solver.lines();
    assert int(lines.len()) > 0 and int(lines.len()) % 6 == 0;
}
