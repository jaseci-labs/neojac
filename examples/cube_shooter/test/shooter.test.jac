test "Twelve flock steps agree with the Python game from the same world seed" {
    world: own World = new_world();
    flock: own list[Boid] = new_flock(&mut world, True);
    for tick in range(12) {
        update_flock(&mut flock, 1.0 / 60.0);
    }
    assert len(flock) == 256;
    assert abs(flock[0].x + 3.8511778184678778) < 0.000000001;
    assert abs(flock[101].y - 5.010383595807858) < 0.000000001;
    assert abs(flock[255].z + 1.3229054329890215) < 0.000000001;
}
