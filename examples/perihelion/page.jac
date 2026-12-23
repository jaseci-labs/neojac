"""Play Perihelion with WebGPU in a browser or JacGame Studio."""
import from jacgame.webgpu { WebGPU }
import from jacgame.gameview { GameView }
import "./night.css";

obj Observatory {
    has gpu: WebGPU,
        camera: Camera,
        link: GameView,
        items: list[any] = [],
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
    async def event(e: any);
    def command(msg: any);
    def snapshot -> any;
}

def failure(link: GameView, error: any);
async def start;

with entry {
    setTimeout(lambda { start() }, 0);
}
