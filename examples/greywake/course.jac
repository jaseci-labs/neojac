"""The harbor route, pilot and recordable controls for each sixty-hertz race."""
import math;

obj Gate {
    has x: float,
        z: float,
        name: str;
}

obj Course {
    has x: float = 0.0,
        z: float = 21.0,
        yaw: float = 0.0,
        speed: float = 0.0,
        tick: int = 0,
        lit: int = 0,
        won: bool = False,
        hits: list[int] = [],
        route: list[Gate] = [
            Gate(x=-3.0, z=12.0, name="Buoy 1"),
            Gate(x=-1.0, z=4.0, name="Buoy 2"),
            Gate(x=5.0, z=-4.0, name="Buoy 3"),
            Gate(x=10.0, z=-10.0, name="Harbor dock"),
        ];
    def pilot -> int;
    def target -> str;
    def advance;
    def rewind(tick: int, hits: list[int]);
}

def throttle(packed: int) -> int;
