graph layers {
    voyage | shore | main;
}

graph spaces {
    space web: browser { entry main; voyage | shore; }
    app greywake { serve web; }
}

graph import {
    voyage ++> main | shore { Voyage }
    shore ++> main { Harbor }
}
