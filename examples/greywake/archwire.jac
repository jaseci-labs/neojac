graph layers {
    regatta | terrain | tide | voyage | shore | main | beacon;
}

graph spaces {
    space web: browser { entry main; terrain | tide | voyage | shore; }
    space races: native { regatta; }
    app greywake { run races; serve web; }
    space coast: native { entry beacon; }
    app beacon { run coast; }
}

graph import {
    regatta ++> main { board_race, race_inputs, Seat, Packet }
    terrain ++> shore { Cell, cell_at, ground, cell_id, SPAN }
    terrain ++> tide { cell_at, ground, cell_id, SPAN, FINE }
    tide ++> voyage { Basin, Contact }
    tide ++> main { Basin }
    voyage ++> main | shore { Voyage }
    shore ++> main { Harbor }
}
