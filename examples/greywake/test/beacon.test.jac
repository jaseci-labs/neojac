test "A camera bookmark restores its flight position and lens" {
    flight = Flight();
    flight.command("camera", "Channel");
    flight.camera.x = 6.4;
    flight.camera.y = 3.5;
    flight.camera.fov = 0.8;
    saved = flight.pose();
    flight.command("home", None);
    flight.command("pose", saved);
    assert flight.pose() == saved;
}
