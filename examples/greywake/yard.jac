"""Turn Beacon's scene into the course to fly and the hoops to draw.

The size of a gate's entity scales the drawn hoop and the opening a pilot must clear.
The race follows the gates in the order the scene lists them.
"""
import math;
import from jacgame.scene { Scene, Row, Component, Inspect, schema }
import from jacgame.layout { Layout }
import from jacgame.objects { Objects }
import from jacgame.cast { Cast, Model }
import from jacgame.editor { Editor }

glob HOOP_MESH: str = "Hoop",
     HOOP_NEXT: str = "Next hoop",
     HOOP_PASSED: str = "Passed hoop";

node Gate(Component) {
    has pitch: float = 1.0;
    can verify with Inspect entry;
}

sem Gate.pitch = "How fast the bell plays when a pilot clears the gate. 2 is an octave "
    "up.";

node Moored(Component) {
    has rope: float = 3.05;
    can verify with Inspect entry;
}

sem Moored.rope = "Length of the rope to the anchor in metres.";

def race_problem(scene: Scene) -> str;

obj Yard {
    has scene: Scene,
        layout: Layout,
        editor: Editor,
        cast: Cast | None = None;
    def init(rows: list[Row], shells: dict[str, list[float]] = {});
    def refresh;
    def course -> list[Hoop];
    def moored -> str;
    def marker -> tuple[float, float, float];
    def rope -> float;
    def dress(objects: Objects);
    def light(cleared: int);
}
