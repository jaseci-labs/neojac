test "the harbor transform table addresses each mesh by its vertex selector" {
    scene = Models();
    scene.create(Course());
    table = scene.matrices();
    assert len(table) == 16 * len(scene.parts);
    for item in scene.parts {
        assert len(item.vertices) == len(item.normals) == len(item.colors);
        assert item.vertices[3] == float(item.index);
        assert table[item.index * 4 + 3] == item.position.x;
    }
}

test "picking the nearest rotated hull respects isolation" {
    trip = Course();
    scene = Models();
    scene.create(trip);
    scene.by_id["launch"].spin(1.1);
    eye = Point(0.0, 0.2, 25.0);
    ray = Point(0.0, 0.0, -1.0);
    assert scene.pick(eye, ray)[0] == "launch";
    scene.draw(trip, 0.0, "freight");
    assert scene.pick(eye, ray)[0] == "freight";
}

test "the wingbeat deforms the wings before holding the glide pose" {
    scene = Models();
    scene.bird();
    wings = scene.by_id["wings"];
    start = wings.vertices;
    scene.flap(0.15);
    assert wings.vertices != start;
    scene.flap(1.8);
    assert wings.vertices == start;
}

test "the lighthouse bounds exclude the sweeping beam" {
    scene = Models();
    scene.create(Course());
    bounds = scene.bounds("light");
    assert bounds[0] > 12 and bounds[3] < 16;
}
