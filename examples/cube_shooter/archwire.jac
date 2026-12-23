graph layers {
    world | swarm | shooter | shooter_headless | arena | source | page;
}

graph spaces {
    space shooter: native { entry shooter; }

    space headless: native { entry shooter_headless; }

    space simulation: wasm { arena; }
    space browser: browser { entry page; }
    space scenes: native { source; }
    app bullseye { run scenes; serve browser, simulation; }

    app shooter { run shooter; }

    app headless { run headless; }
}

graph import {
    world ++> swarm { World, rand_range }
    swarm ++> shooter | arena { Boid, new_flock, update_flock }
    world ++> arena { DEG2RAD }
    source ++> page { scene }
    type arena ++> page { Scene }
    arena ++> page { init, shutdown, frame, score, shots, data_size }
    world ++> shooter | shooter_headless | arena { World, new_world, move, advance }
}
