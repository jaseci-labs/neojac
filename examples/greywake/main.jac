"""Greywake, a time trial with input recording and scene inspection."""
import from gameview { GameView }
import from js { js_import }
import "./harbor.css";

obj Helm {
    has world: Harbor,
        link: any = None,
        keys: any = None,
        mode: str = "Paused",
        drag: any = None,
        past: list[int] = [],
        last: float = 0.0,
        left: float = 0.0,
        samples: list[float] = [],
        bell: any = None,
        hud: any = None,
        dirty: bool = True,
        shot: str = "",
        matched: any = None;

    def setup;
    def chime;
    def resize;
    def step;
    def seek(tick: int);
    def pilot -> int;
    def play(mode: str);
    def event(e: any);
    def compare(take: any);
    def handle(msg: any);
    def snapshot -> any;
    def frame(now: float);
}

async def start;

with entry {
    setTimeout(lambda { start() }, 0);
}
