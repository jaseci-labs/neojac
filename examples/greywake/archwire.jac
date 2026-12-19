graph layers {
    terrain | tide | voyage | shore | main;
}

graph spaces {
    space web: browser { entry main; terrain | tide | voyage | shore; }
    app greywake { serve web; }
}

graph import {
    terrain ++> shore { Cell, cell_at, ground, cell_id, SPAN }
    terrain ++> tide { cell_at, ground, cell_id, SPAN, FINE }
    tide ++> voyage { Basin, Contact }
    tide ++> main { Basin }
    voyage ++> main | shore { Voyage }
    shore ++> main { Harbor }
}
