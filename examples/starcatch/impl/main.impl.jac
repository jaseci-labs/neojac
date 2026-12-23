impl draw(gpu: FrameGraph, art: Art, star: Drop) {
    art.sky.reset();
    art.background();
    art.star(float(star.x), float(star.y));
    art.paddle(star.paddle);
    art.label(f"STREAK {star.score}", 16.0);
    art.layer.submit(gpu, art.sky);
    gpu.frame({});
}

impl benchmark(gpu: FrameGraph, art: Art, hardware: bool) {
    print("Vulkan", gpu.adapter, "driver", gpu.driver, "software", gpu.software);
    if hardware and gpu.software {
        raise RuntimeError("hardware validation requires a physical GPU");
    }
    star = Drop();
    def run(count: int) {
        for tick in range(count) {
            star.advance(star.x / 640.0, 1);
            draw(gpu, art, star);
        }
        gpu.finish();
    }
    run(60);
    frames = 600;
    start = time.perf_counter();
    run(frames);
    average = (time.perf_counter() - start) * 1000.0 / frames;
    print(
        "Star Catch",
        frames,
        "frames, mean completion ms",
        average,
        "streak",
        star.score,
    );
    if hardware and average > 1000.0 / 60.0 {
        raise RuntimeError("Star Catch missed the 60 Hz frame budget");
    }
}
