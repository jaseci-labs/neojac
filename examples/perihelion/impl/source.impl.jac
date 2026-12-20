impl starlight -> File {
    plan = WebGraph(1280, 720);
    build(plan);
    return File(plan.pack(), "application/octet-stream");
}
