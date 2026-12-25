"""JacGame view, input and benchmark clock used by each Cube Shooter simulation."""
import math;
import os;
import time;
import from jacgame.render { FrameGraph, FramePlan }
import from jacgame.studio { Inspector }
import from jacgame.draw { Rectangles, Primitives, Boxes }
import from jacgame.canvas { RectBatch }
import from jacgame.geometry { Geometry }
import from jacgame.camera { Perspective }
import from jacgame.font { BitmapFont, pixel_font }

glob CUBE_KEYS: dict[int, str] = {
    87: "KeyW",
    65: "KeyA",
    83: "KeyS",
    68: "KeyD",
    32: "Space",
    262: "ArrowRight",
    263: "ArrowLeft",
    264: "ArrowDown",
    265: "ArrowUp",
};

obj:pub Stage {
    has boxes: Boxes = Boxes(31, 2),
        overlay: Rectangles = Rectangles(512, 3, "HUD"),
        font: BitmapFont = pixel_font(),
        eye: Perspective = Perspective(
            0.0, 0.0, 0.0, fov=math.pi / 3.0, near=0.05, far=400.0
        ),
        grid_lines: int = 0;
    def install(plan: FramePlan);
    def crosshair(hud: RectBatch, width: float, height: float);
}

obj:pub View {
    has window: Inspector,
        gpu: FrameGraph,
        seconds: float,
        flock: bool,
        hud: RectBatch,
        stage: Stage = Stage(),
        boxes: list[f32] = [],
        trails: list[f32] = [],
        tab: bool = False,
        click: bool = False,
        fullscreen: bool = False,
        mx: float = 0.0,
        my: float = 0.0,
        dx: float = 0.0,
        dy: float = 0.0,
        start: float = 0.0,
        last: float = 0.0,
        count: int = 0,
        completed: float = 0.0,
        intervals: list[float] = [],
        fps: int = 0,
        mark: float = 0.0,
        sample: int = 0,
        paused: bool = False,
        owed: int = 0,
        ticks: int = 0,
        score: int = 0,
        still: str = "";
    def input;
    def complete;
    def state -> dict[str, any];
    def command(op: str, value: any);
}

def:pub cube_open -> View;
def:pub cube_close(view: View) -> bool;
def:pub cube_flock(view: View) -> bool;
def:pub cube_step(view: View) -> float;
def:pub cube_key(view: View, key: int) -> bool;
def:pub cube_yaw(view: View) -> float;
def:pub cube_pitch(view: View) -> float;
def:pub cube_box(view: View, x: float, y: float, z: float, size: float, color: int);
def:pub cube_trail(
    view: View, x: float, y: float, z: float, vx: float, vy: float, vz: float
);
def:pub cube_present(
    view: View, x: float, y: float, z: float, yaw: float, pitch: float, score: int
) -> bool;
