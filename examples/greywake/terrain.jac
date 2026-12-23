"""The sampled coastline shared by streamed landscape meshes and rigid contacts."""
import math;

glob SPAN: int = 32,
     FINE: int = 32,
     COARSE: int = 8;

obj Cell {
    has x: int,
        z: int,
        steps: int,
        slot: int,
        first: int = 0,
        samples: list[float] = [];
    def rows -> list[float];
    def faces -> list[int];
}

obj TerrainWindow {
    has vertices: int = 0,
        indices: int = 0,
        center: str = "",
        cells: dict[str, Cell] = {},
        entered: list[Cell] = [],
        evicted: list[Cell] = [],
        loaded: int = 0,
        discarded: int = 0;
    def focus(x: float, z: float) -> bool;
    def streaming -> dict[str, any];
}

def cell_id(x: int, z: int) -> str;
def cell_at(v: float) -> int;
def height(x: float, z: float) -> float;
def ground(cx: int, cz: int, steps: int) -> list[float];
