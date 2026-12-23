"""Harbor scene parts, local triangle meshes, world transforms and picking."""
import math;

obj Part {
    has id: str,
        name: str,
        kind: str,
        region: str,
        behavior: str,
        position: Point,
        index: int,
        group: str,
        first: int = 0,
        active: bool = True,
        visible: bool = True,
        tint: int = -1,
        alpha: float = 1.0,
        vertices: list[float] = [],
        normals: list[float] = [],
        colors: list[float] = [],
        palette: list[str] = [],
        rotation: list[float] = [0.0, 0.0, 0.0, 1.0],
        basis: list[float] = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0];
    def orient(x: float, y: float, z: float, w: float);
    def spin(yaw: float, roll: float = 0.0);
    def transform(p: Point) -> Point;
    def local(p: Point, origin: bool) -> Point;
    def matrix -> list[float];
    def hit(eye: Point, ray: Point, nearest: float) -> float;
    def tri(a: Point, b: Point, c: Point, color: int, glow: float = 0.0);
    def quad(a: Point, b: Point, c: Point, d: Point, color: int, glow: float = 0.0);
    def box(
        x: float,
        y: float,
        z: float,
        width: float,
        height: float,
        depth: float,
        color: int,
        glow: float = 0.0,
    );
    def taper(
        x: float,
        y: float,
        z: float,
        bottom: float,
        top: float,
        height: float,
        sides: int,
        color: int,
        scale: float = 1.0,
        glow: float = 0.0,
    );
    def globe(
        x: float,
        y: float,
        z: float,
        rx: float,
        ry: float,
        rz: float,
        steps: int,
        color: int,
        glow: float = 0.0,
    );
    def ring;
    def cone;
}

obj Models {
    has parts: list[Part] = [],
        by_id: dict[str, Part] = {},
        count: int = 0,
        arm: float = 0.0,
        wrist: float = 0.0,
        opaque: int = 0,
        beam: int = 0;
    def add(
        id: str,
        name: str,
        kind: str,
        region: str,
        behavior: str,
        x: float,
        y: float,
        z: float,
        group: str = "",
    ) -> Part;
    def create(trip: Course);
    def headland;
    def woods;
    def boat(part: Part);
    def bird;
    def flap(seconds: float);
    def draw(trip: Course, seconds: float, isolated: str);
    def matrices -> list[float];
    def pick(eye: Point, ray: Point) -> tuple[str, float];
    def bounds(id: str) -> list[float];
}

def trace(
    v: list[float], faces: list[int], o: Point, d: Point, nearest: float
) -> float;
