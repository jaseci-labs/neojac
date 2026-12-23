"""Fly the Beacon course or watch the camera tour on WebGPU."""
import asyncio;
import from "@jac/wasm_host" { bind_na_host }
import from jacgame.webgpu { WebGPU, ViewHistory }
import from jacgame.gameview { GameView, SequenceClock, ActionMap }
import from jacgame.camera { ViewTargets, Perspective }
import math;
import from jacgame.streaming { DetailPlan }
import from jacgame.objects { Objects, Cue }
import "./passage.css";

obj RockAtlas {
    has player: WebGPU,
        mem: any = None,
        stats: dict[str, int] = {},
        active: bool = False;
    def write_rock(
        slot: int,
        x: int,
        y: int,
        width: int,
        height: int,
        data: int,
        level: int,
        plane: int,
    );
    def count_rock(
        resolution: int,
        size: int,
        capacity: int,
        resident: int,
        pending: int,
        loaded: int,
        evicted: int,
    );
}

obj Screening {
    has player: WebGPU,
        link: GameView,
        temporal: ViewHistory,
        targets: ViewTargets,
        cloth: any,
        buoy: any,
        actions: ActionMap,
        objects: Objects,
        rock: RockAtlas,
        canopy: DetailPlan = DetailPlan(),
        race: AirRace postinit,
        orders: list[int] = [],
        due: list[int] = [],
        scene: any = None,
        scene_commands: list[str] = [],
        flying: bool = False,
        last: float = -1.0,
        tick: int = 0,
        mode: str = "Sequence",
        selection: str = "Atmosphere",
        passes: list[any] = [],
        position: float = -1.0,
        clock: SequenceClock = SequenceClock(),
        submitted: float = 0.0,
        completions: list[float] = [],
        matched: any = None,
        history: list[float] = [],
        still: str = "",
        pending: int = 0,
        panel: any = None;
    def postinit;
    def heed(notes: any);
    async def direct(op: str, value: any);
    def launch;
    def controls;
    def action(name: str);
    def launch_run;
    def cut;
    def advance(now: float);
    def recorded(values: dict[str, float]) -> Perspective;
    async def view(position: float, settle: bool) -> tuple[dict[str, float], set[str]];
    def show(values: dict[str, float], hidden: set[str], fresh: bool);
    def motion(tick: int) -> any;
    async def frame(now: float);
    async def capture(tick: int) -> str;
    async def draw(position: float, measure: bool = False);
    def play(mode: str);
    def seek(tick: int);
    async def command(msg: any);
    def items -> list[any];
    def snapshot -> any;
}

def stop(link: GameView, error: any);
async def start;

with entry {
    setTimeout(lambda { start() }, 0);
}
