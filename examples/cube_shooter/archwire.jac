graph layers {
    world | swarm | shooter | shooter_headless | page;
}

graph spaces {
    space shooter: native { entry shooter; }
    space hall: wasm { entry shooter; }
    space browser: browser { entry page; }
    space headless: native { entry shooter_headless; }

    app shooter { run shooter; }
    app bullseye { serve browser, hall; }
    app headless { run headless; }
}

graph import {
    world ++> swarm { World, rand_range }
    swarm ++> shooter { Boid, new_flock, update_flock }
    world ++> shooter | shooter_headless { World, new_world, move, advance }
}
