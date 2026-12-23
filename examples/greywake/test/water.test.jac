test "a pontoon follows the hull orientation and translation" {
    point = Pontoon(2.0, -4.0);
    point.place(7.0, 2.0, 9.0, 0.5, 0.5, 0.5, 0.5, 0.0, 0.0, 0.0);
    assert (point.x, point.y, point.z) == (3.0, 4.0, 9.0);
}

test "a pontoon damps vertical motion at the point of application" {
    point = Pontoon(2.0, -4.0);
    point.place(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 0.5, -0.5);
    assert point.lift(0.0, 3.0, 10.0, 0.5, 40.0, 2.0, 25.0) == 18.0;
}

test "a dry pontoon has no lift even while falling fast" {
    point = Pontoon(0.0, 0.0, y=0.5, rate=-100.0);
    assert point.lift(0.0, 3.0, 10.0, 0.5, 40.0, 2.0, 25.0) == 0.0;
}

test "a pontoon limits upward acceleration in deep water" {
    point = Pontoon(0.0, 0.0);
    assert point.lift(10.0, 2.0, 10.0, 0.5, 40.0, 2.0, 25.0) == 50.0;
}

test "a pontoon never pulls a rising hull into the water" {
    point = Pontoon(0.0, 0.0, rate=100.0);
    assert point.lift(0.0, 3.0, 10.0, 0.5, 40.0, 2.0, 25.0) == 0.0;
}

test "pontoon immersion fades propulsion between the draft and full travel" {
    point = Pontoon(0.0, 0.0);
    assert [point.immersion(h, 0.5, 0.25) for h in [-1.0, -0.375, 0.0]] == [
        0.0, 0.5, 1.0,
    ];
}

test "a rolling hull transfers lift to the lower side" {
    boat = Hull(0.58, 1.1);
    boat.sample(
        0.0,
        0.0,
        0.0,
        0.0,
        0.0,
        math.sin(0.35),
        math.cos(0.35),
        0.0,
        0.0,
        0.0,
        400.0,
        1.0,
    );
    assert min(boat.forces[:2]) > 0.0 and max(boat.forces[2:]) == 0.0;
}

test "a pitching hull transfers lift to the lower end" {
    boat = Hull(0.58, 1.1);
    boat.sample(
        0.0, 0.0, 0.0, math.sin(0.2), 0.0, 0.0, math.cos(0.2), 0.0, 0.0, 0.0, 400.0, 1.0
    );
    assert min(boat.forces[1::2]) > 0.0 and max(boat.forces[::2]) == 0.0;
}

test "an airborne launch loses propeller thrust" {
    boat = Hull(0.58, 1.1);
    boat.sample(0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 400.0, 1.0);
    boat.drive(1, 1, 0.5, 0.0, 0.0, 0.0, 400.0);
    assert (boat.thrust_x, boat.thrust_z, boat.torque) == (0.0, 0.0, 0.0);
}
