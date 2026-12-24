test "all steering and throttle pairs round trip through one recorded input" {
    for motor in [-1, 0, 1] {
        for steer in [-1, 0, 1] {
            assert throttle(steer + 3 * motor) == motor;
        }
    }
}

test "the pilot takes the short turn across the heading wrap" {
    course = Course(x=-2.9, z=0.0, yaw=math.pi - 0.06);
    assert course.pilot() == 4;
}

test "a later buoy cannot be lit before the first" {
    course = Course(x=-1.0, z=4.0);
    course.advance();
    assert course.target() == "Buoy 1" and not course.hits;
}

test "the first dock arrival stops the clock" {
    course = Course();
    for gate in course.route {
        course.x = gate.x;
        course.z = gate.z;
        course.advance();
    }
    course.advance();
    assert course.target() == "Docked" and course.tick == 4;
}

test "sailing after rewind leaves the saved splits unchanged" {
    saved = [86, 172, 273];
    course = Course(x=10.0, z=-10.0);
    course.rewind(350, saved);
    course.advance();
    assert course.hits == [86, 172, 273, 351] and saved == [86, 172, 273];
}
