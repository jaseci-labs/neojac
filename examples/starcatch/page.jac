"""Play Star Catch using the WebGPU player with pointer and touch steering."""
import from jacgame.webgpu { WebGPU }
import from jacgame.gameview { GameView, SequenceClock }
import "./star.css";

obj Board {
    has gpu: WebGPU,
        link: GameView,
        star: Drop = Drop(),
        mouse: float = 0.5,
        clock: SequenceClock = SequenceClock(),
        previous: int = 0,
        tick: int = 0,
        playing: bool = True,
        shot: str = "",
        score: int = -1,
        shapes: dict[str, any] = {},
        times: list[float] = [],
        last: float = 0.0;
    def launch;
    def steer(e: any);
    def draw(
        name: str, first: int, x: float = 0.0, y: float = 0.0, colors: bool = True
    ) -> int;
    def show;
    def frame(now: float);
    def command(op: str, value: any = None);
    def snapshot -> any;
}

def failure(link: GameView, error: any);
async def start;

with entry {
    setTimeout(lambda { start() }, 0);
}
