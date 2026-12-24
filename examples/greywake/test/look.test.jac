test "each harbor camera aims its central ray at the tracked subject" {
    lens = Lens();
    trip = Course(x=10.0, z=40.0, yaw=1.12);
    for mode in ["Orbit", "Fly", "Dolly", "Map", "Player"] {
        lens.view = mode;
        lens.track(trip, 16.0 / 9.0);
        ray = lens.ray(0.0, 0.0);
        x = lens.subject.x - lens.eye.x;
        y = lens.subject.y - lens.eye.y;
        z = lens.subject.z - lens.eye.z;
        distance = math.sqrt(x * x + y * y + z * z);
        assert abs(ray.x * x + ray.y * y + ray.z * z - distance) < 1e-10;
    }
}

test "picking retains the vertical field of view when the display widens" {
    lens = Lens(azimuth=0.0, pitch=0.0);
    lens.track(Course(), 2.0);
    corner = lens.ray(1.0, 1.0);
    assert abs(corner.x - 2 * corner.y) < 1e-10;
    assert abs(corner.y / -corner.z - math.tan(22 * math.pi / 180)) < 1e-10;
}

test "the automatic track loops at exactly sixteen seconds" {
    lens = Lens(view="Dolly", ticks=47);
    lens.track(Course(), 1.0);
    eye = lens.eye.xyz();
    lens.ticks += 960;
    lens.track(Course(), 1.0);
    assert lens.eye.xyz() == eye;
}

test "flying translates the orbit center along the viewing plane" {
    lens = Lens(view="Fly", azimuth=0.0, pitch=0.0);
    lens.track(Course(), 1.0);
    lens.fly(5.0, 2.0);
    assert lens.aim.xyz() == [5.0, 3.0, -13.0];
}
