"""Rigid hulls, buoyancy and collision events for the navigation channel."""

obj Contact {
    has tick: int,
        other: str,
        speed: float;
}

obj Basin {
    has engine: any,
        launch: Hull = Hull(0.58, 1.1),
        cargo: Hull = Hull(0.48, 0.48),
        space: any = None,
        queue: any = None,
        hull: any = None,
        freight: any = None,
        shapes: any = None,
        zone: str = "",
        tiles: dict[str, float] = {},
        contacts: list[Contact] = [];

    def open;
    def close;
    def body(id: str, x: float, y: float, z: float, shape: any, mobile: bool) -> any;
    def terrain;
    def restore(data: any, tiles: dict[str, float]);
    def lift(body: any, hull: Hull, seconds: float);
    def sail(turn: int, power: int, tick: int);
    def heading -> float;
    def hit(a: float, b: float, started: bool, tick: int, speed: float);
    def inspect -> any;
}
