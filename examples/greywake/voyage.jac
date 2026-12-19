"""Steering and navigation at sixty simulation ticks per second."""

obj Gate {
    has x: float,
        z: float,
        name: str;
}

obj Voyage {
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

    def step(steer: int, motor: int);
    def target -> str;
}
