graph layers {
    drop | art | main | page;
}

graph spaces {
    space desktop: native { entry main; }
    space web: wasm { entry main; }
    space page: browser { entry page; }
    app starcatch { run desktop; }
    app starlight { serve page, web; }
}

graph import {
    drop ++> main { Drop }
    art ++> main { Art }
}
