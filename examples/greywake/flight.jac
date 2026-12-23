"""Simulate Beacon flight, checkpoint timing, collisions and replay."""
import from jacgame.physics { Body }
import from jacgame.play { Clock, Tape }
import from jacgame.camera { Sun, Perspective }
import math;

glob HOOP_RADIUS: float = 2.1,
     HOOP_POINTS: int = 384,
     MOST_GATES: int = 8;

def daylight(elapsed: float) -> Sun;
def thrust_frame(side: int, lift: int, thrust: int) -> int;

def coast_height(x: float, z: float) -> float;

obj Hoop {
    has id: str,
        name: str,
        x: float,
        y: float,
        z: float,
        radius: float = HOOP_RADIUS,
        facing: tuple[float, float, float] = (0.0, 0.0, 1.0),
        pitch: float = 1.0;
    def item -> dict[str, any];
    def note -> dict[str, any];
}

def read_hoop(held: any) -> Hoop;
def hoop_bands(ordinal: int) -> list[float];

obj AirRace {
    has course: list[Hoop],
        clock: Clock = Clock(),
        tape: Tape = Tape(capacity=36000),
        ship: Body = Body(0.0, 6.0, -30.0, 1.0, 0.32),
        hits: list[int] = [],
        mode: str = "Live";
    def valid(frames: any) -> bool;
    def cockpit -> Perspective;
    def move(input_frame: int);
    def auto_input -> int;
    def can_advance -> bool;
    def advance(input_frame: int);
    def seek(tick: int);
    def reroute(course: list[Hoop]);
    def begin(mode: str);
    def objective -> str;
    def result(theirs: list[int]) -> str;
    def path -> list[dict[str, any]];
}
