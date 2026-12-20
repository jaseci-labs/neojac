"""Play Perihelion with WebGPU in a browser or Game Studio."""
import from webgpu { WebGPU }
import from gameview { GameView }
import "./night.css";

obj Observatory {
    has gpu: WebGPU,
        camera: Camera,
        items: list[any] = [],
        link: any = None,
        keys: set[int] = set(),
        dragging: bool = False,
        x: float = 0.0,
        y: float = 0.0,
        last: float = 0.0,
        dirty: bool = True,
        shot: str = "",
        times: list[float] = [];
    def launch;
    def frame(now: float);
    def event(e: any);
    def command(msg: any);
    def snapshot -> any;
}

def failure(error: any);
async def start;

with entry {
    setTimeout(lambda { start() }, 0);
}
