"""Native vessel dynamics, streamed contact shapes and replay checkpoints."""
import math;
import from std.vec { Vec }

obj Impact {
    has tick: int,
        other: str,
        speed: float;
}

obj Save {
    has tick: int,
        hits: list[int],
        contacts: list[Impact];
}

obj Trial(Course) {
    has solver: own Solver = Solver.new(),
        launch: Hull = Hull(0.58, 1.1),
        cargo: Hull = Hull(0.48, 0.48),
        saves: list[Save] = [],
        contacts: list[Impact] = [],
        zone: list[int] = [];
    def start;
    def terrain;
    def lift(cargo: bool, hull: Hull);
    def sync;
    def input(packed: int);
    def record;
    def fork;
    def seek(tick: int, past: list[int]);
}
