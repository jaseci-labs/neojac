graph layers {
    drop | art | main | source | page;
}

graph spaces {
    space game: native { entry main; }
    space sky: browser { entry page; }
    space bake: native { source; }
    app starcatch { run game; }
    app starlight { run bake; serve sky; }
}

graph import {
    drop ++> main | page { Drop }
    art ++> main | source { Art }
    source ++> page { scene }
}
