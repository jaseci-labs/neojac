graph layers {
    """Course, waves, landscape, models, cameras and portable drawing stages."""
    layer harbor { terrain | water | course | look | model | stage | seascape; }
    """Harbor racing, boat physics, multiplayer sessions and scene inspection."""
    layer racing { regatta | tide | voyage | shore | main; }
    """Native rigid bodies and snapshots for the harbor race."""
    layer marine { dynamics.* | trial | pier | launch; }
    """Beacon Sound flight, terrain, recording and WebGPU presentation."""
    layer headland { flight | yard | beacon | pilot | film | passage | stone | quarry; }
}

graph spaces {
    space channel: native { entry launch; pier | trial; }
    app launch { run channel; }
    space web: browser { entry main; tide | voyage | shore; }
    space races: native { regatta; }
    app greywake { run races; serve web; }
    space coast: native { entry pilot; }
    space tour: browser { entry passage; }
    space bake: native { film; }
    space rocks: wasm { quarry; }
    app passage { run bake; serve tour, rocks; }
    app beacon { run coast; }
}

graph import {
    trial ++> pier { Trial }
    stage ++> pier { Stage }
    seascape ++> pier { channel }
    pier ++> launch { sail }
    dynamics ++> trial { Solver }
    course ++> trial { Course, throttle }
    terrain ++> trial { ground, cell_at, SPAN, FINE }
    water ++> trial { Hull, heading }
    """The native time trial uses the same hull and route as browser races."""
    edge Sailing: harbor --> marine;
    model ++> seascape { Models }
    terrain ++> seascape { TerrainWindow, FINE }
    """The race presents the shared course and its scene."""
    edge Scene: harbor --> racing;
    model ++> stage { Models, trace }
    look ++> stage { Lens }
    course ++> stage { Course }
    terrain ++> stage { TerrainWindow, SPAN }
    look ++> model { Point }
    course ++> model { Course }
    flight ++> yard { Hoop, HOOP_POINTS, HOOP_RADIUS, MOST_GATES, hoop_bands }
    flight ++> beacon {
        AirRace,
        HOOP_POINTS,
        HOOP_RADIUS,
        MOST_GATES,
        coast_height,
        daylight,
        thrust_frame,
    }
    yard ++> beacon { Yard, HOOP_MESH, UNIT }
    yard ++> film { Yard, hoop_stock }
    flight ++> passage {
        AirRace,
        HOOP_POINTS,
        hoop_bands,
        read_hoop,
        daylight,
        thrust_frame,
    }
    stone ++> beacon | quarry { ROCK_GRID, ROCK_SPAN, stone_tile }
    quarry ++> passage { focus_rock }
    beacon ++> pilot { run }
    beacon ++> film { record_tour, beacon_yard }
    film ++> passage { crossing, direct_scene }
    regatta ++> main { board_race, race_inputs, Seat, Packet }
    terrain ++> tide { cell_at, ground, cell_id, SPAN, FINE }
    water ++> tide { Hull, heading }
    course ++> look { Course }
    stage ++> shore | regatta { Stage }
    course ++> regatta { Course }
    model ++> shore | main { Part }
    seascape ++> regatta { channel }
    regatta ++> shore { harbor_plan }
    course ++> voyage { Course, throttle }
    tide ++> voyage { Basin, Contact }
    tide ++> main { Basin }
    voyage ++> main | shore { Voyage }
    shore ++> main { Harbor }
}
