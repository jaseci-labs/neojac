graph layers {
    main | disk | camera | page;
}

graph spaces {
    space orbit: native { entry main; }
    space web: wasm { entry main; }
    space sky: browser { entry page; }
    app perihelion { run orbit; }
    app observatory { serve sky, web; }
}

graph import {
    disk ++> main { build }
    camera ++> main { Camera, notes }
}
