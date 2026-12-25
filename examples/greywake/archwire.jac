graph layers {
    """Course, waves, landscape, models, cameras and portable drawing stages."""
    layer harbor { terrain | water | course | look | model | stage | seascape; }
    """Harbor racing: a boat's run, races between boats, the player and its page."""
    layer racing { trial | regatta | pier | launch | main; }
    """Beacon Sound flight, terrain and its page."""
    layer headland { flight | yard | beacon | pilot | stone | passage; }
}

graph spaces {
    space channel: native { entry launch; }
    app launch { run channel; }
    space bay: wasm { entry launch; }
    space web: browser { entry main; }
    app greywake { serve web, bay; }
    space coast: native { entry pilot; }
    app beacon { run coast; }
    space sound: wasm { entry pilot; }
    space tour: browser { entry passage; }
    app passage { serve tour, sound; }
}

graph import {
    trial ++> pier { Trial }
    regatta ++> pier { Fleet, host, connect }
    stage ++> pier { Stage }
    seascape ++> pier { channel }
    pier ++> launch { sail }
    course ++> trial { Course, throttle }
    terrain ++> trial { cell_at, cell_id, ground, SPAN, FINE }
    water ++> trial { Hull, heading }
    model ++> seascape { Models }
    terrain ++> seascape { TerrainWindow, FINE }
    """The race presents the shared course and its scene."""
    edge Scene: harbor --> racing;
    model ++> stage { Models, trace }
    look ++> stage { Lens }
    course ++> stage { Course }
    course ++> look { Course }
    terrain ++> stage { TerrainWindow, SPAN }
    look ++> model { Point }
    course ++> model { Course }
    flight ++> yard { Hoop, HOOP_RADIUS, MOST_GATES }
    flight ++> beacon {
        AirRace,
        HOOP_POINTS,
        HOOP_RADIUS,
        MOST_GATES,
        coast_height,
        daylight,
        hoop_bands,
        thrust_frame,
    }
    yard ++> beacon { Yard, HOOP_MESH, HOOP_NEXT, HOOP_PASSED }
    stone ++> beacon { ROCK_GRID, ROCK_SPAN, stone_tile }
    beacon ++> pilot { run }
}
