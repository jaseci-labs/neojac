"""Harbor camera tracks and screen rays for play, selection and recorded views."""
import math;

obj Point {
    has x: float = 0.0,
        y: float = 0.0,
        z: float = 0.0;
    def move(x: float, y: float, z: float);
    def xyz -> list[float];
}

obj Lens {
    has aim: Point = Point(3.0, 3.0, -8.0),
        radius: float = 38.0,
        azimuth: float = -0.12,
        pitch: float = 0.12,
        view: str = "Orbit",
        ticks: int = 0,
        eye: Point = Point(),
        subject: Point = Point(),
        cy: float = 1.0,
        sy: float = 0.0,
        cp: float = 1.0,
        sp: float = 0.0,
        fx: float = 1.0,
        fy: float = 1.0;
    def projection -> dict[str, float];
    def home;
    def pose -> dict[str, any];
    def track(trip: Course, aspect: float);
    def fly(ahead: float, side: float);
    def ray(x: float, y: float) -> Point;
}
