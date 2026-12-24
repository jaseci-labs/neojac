"""One boat's run down the channel: its hulls, buoyancy, collisions and checkpoints."""
import math;
import from jacgame.animation { Transform }
import from jacgame.dynamics { Motion, Shape, Vector, World }

glob STEP: float = 1.0 / 60,
     REACH: int = 2,
     DENSITY: float = 450.0,
     TILES: dict[str, Shape] = {};

obj Impact {
    has tick: int,
        other: str,
        speed: float;
}

obj Save {
    has tick: int,
        hits: list[int],
        contacts: list[Impact],
        state: bytes;
}

obj Trial(Course) {
    has space: World = World(capacity=64, workers=1),
        names: dict[int, str] = {},
        hull: int = 0,
        freight: int = 0,
        launch: Hull = Hull(0.58, 1.1),
        cargo: Hull = Hull(0.48, 0.48),
        saves: list[Save] = [],
        contacts: list[Impact] = [];
    def postinit;
    def moored(id: str, half: Vector, z: float, drag: float) -> int;
    def fixed(id: str, shape: Shape, x: float, z: float);
    def lift(key: int, hull: Hull, half: Vector) -> Motion;
    def boat -> Motion;
    def load -> Motion;
    def sync;
    def input(packed: int);
    def record;
    def fork;
    def seek(tick: int, past: list[int]);
    def lines(limit: int) -> list[float];
}

def tile(x: int, z: int) -> Shape;
def displaced(half: Vector) -> float;
