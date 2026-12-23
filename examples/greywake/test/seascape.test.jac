import from look { Lens }
import from course { Course }

test "the harbor water moves between simulation ticks" {
    lens = Lens(view="Player");
    lens.track(Course(), 1.6);
    values = lens.projection();
    values["sea_x"] = 0.0;
    values["sea_z"] = 32.0;
    plan = FrameGraph(160, 100, depth=True);
    try {
        coast(plan);
        plan.frame(values);
        plan.finish();
        still = plan.capture();
        values["seconds"] = 1.0;
        plan.frame(values);
        plan.finish();
        now = plan.capture();
        assert still[:640] == now[:640] and still[60000:] != now[60000:];
    } finally {
        plan.close();
    }
}

test "the harbor sky and waves serialize for WebGPU" {
    plan = WebGraph(160, 100, depth=True);
    coast(plan);
    assert len(plan.pack()) > 0;
}

test "harbor geometry follows the launch transform without a mesh upload" {
    trip = Course();
    scene = Models();
    scene.create(trip);
    lens = Lens(view="Player");
    lens.track(trip, 1.6);
    plan = FrameGraph(160, 100, depth=True);
    try {
        harbor(plan, scene);
        plan.set_draw_count("Edges", 0);
        values = lens.projection();
        plan.frame(values);
        plan.finish();
        original = plan.capture();
        scene.by_id["launch"].position.x = 4.0;
        plan.patch(0, 3 * scene.count, [f32(x) for x in scene.matrices()]);
        plan.frame(values);
        plan.finish();
        moved = plan.capture();
        assert moved != original;
        scene.by_id["launch"].position.x = 0.0;
        plan.patch(0, 3 * scene.count, [f32(x) for x in scene.matrices()]);
        plan.frame(values);
        plan.finish();
        assert plan.capture() == original;
    } finally {
        plan.close();
    }
}

test "the complete harbor plan serializes with landscape and inspection passes" {
    scene = Models();
    scene.create(Course());
    land = TerrainWindow();
    land.focus(0.0, 0.0);
    plan = WebGraph(160, 100, depth=True);
    channel(plan, scene, land);
    assert len(plan.pack()) > 0;
}

test "crossing a tile boundary and returning restores the Vulkan landscape" {
    land = TerrainWindow();
    land.focus(0.0, 0.0);
    lens = Lens(view="Map");
    lens.track(Course(), 1.6);
    values = lens.projection();
    values["streaming"] = 0.0;
    gpu = FrameGraph(160, 100, depth=True);
    try {
        landscape(gpu, land);
        gpu.set_draw_count("Contours", 0);
        gpu.frame(values);
        gpu.finish();
        initial = gpu.capture();
        for x in [64.0, 0.0] {
            land.focus(x, 0.0);
            for tile in land.entered {
                gpu.patch(1, tile.first, [f32(n) for n in tile.rows()]);
            }
            gpu.frame(values);
            gpu.finish();
            assert (gpu.capture() == initial) == (x == 0.0);
        }
    } finally {
        gpu.close();
    }
}
