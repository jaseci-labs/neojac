"""Play Cube Shooter with the shared simulation, stage and Studio controls."""
import asyncio;
import from "@jac/wasm_host" { bind_na_host }
import from jacgame.webgpu { WebGPU }
import from jacgame.gameview { GameView, SequenceClock, ActionMap }
import "./shooter.css";

obj Bridge {
    has mem: any = None;
}

obj Player {
    has gpu: WebGPU,
        link: GameView,
        host: Bridge,
        flock: bool,
        game: Scene | None = None,
        keys: ActionMap = ActionMap({
            "KeyW": "forward",
            "KeyS": "back",
            "KeyD": "right",
            "KeyA": "left",
            "ArrowLeft": "turnLeft",
            "ArrowRight": "turnRight",
            "ArrowUp": "up",
            "ArrowDown": "down",
            "Space": "fire",
            "Tab": "capture",
            "KeyF": "fullscreen",
            "Escape": "pause",
            "KeyP": "pause",
            "KeyR": "home",
        }),
        dx: float = 0.0,
        dy: float = 0.0,
        trigger: bool = False,
        live: bool = True,
        tick: int = 0,
        previous: int = 0,
        clock: SequenceClock = SequenceClock(),
        points: int = 0,
        fired: int = 0,
        camera: list[float] = [],
        times: list[float] = [],
        last: float = 0.0,
        rate: int = 0,
        mark: float = 0.0,
        count: int = 0,
        still: str = "",
        glyphs: dict[str, any] = {},
        hud_score: int = -1,
        hud_rate: int = -1;
    def listen;
    def clear;
    def play(enabled: bool);
    async def lock(enabled: bool);
    async def screen;
    async def update(steps: int);
    def render(data: any);
    def hud;
    async def loop(now: float);
    async def command(msg: any);
    def snapshot -> any;
    def fail(error: any);
}

async def start;

with entry {
    setTimeout(lambda { start() }, 0);
}
