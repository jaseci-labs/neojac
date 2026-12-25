"""The harbor player: its controls, race, picture, sound and Studio connection."""
import argparse;
import math;
import sys;
import time;
import from jaclang.comptime { embed }
import from jacgame.render { FrameGraph }
import from jacgame.studio { Inspector }
import from jacgame.dynamics { Motion }
import from jacgame.draw { Layer }
import from jacgame.hud { Panel }
import from jacgame.play { Clock, ActionMap, Tape }
import from jacgame.audio { Mixer, Sound }

comptime BELL: bytes = embed("sound/harbor.wav");

glob GUIDES: int = 230000;

obj Captain(Stage) {
    has trip: Trial = Trial(),
        tape: Tape = Tape(36000),
        clock: Clock = Clock(limit=15),
        mode: str = "Paused",
        mixer: Mixer = Mixer(),
        bell: int = -1,
        capture: bool = False,
        comparison: any = None,
        dragging: bool = False,
        moved: float = 0.0,
        last_x: float = 0.0,
        last_y: float = 0.0,
        fleet: Fleet | None = None,
        rivals: dict[int, Trial] = {},
        shown: int = 0,
        overlay: Layer = Layer("HUD", 8192, 13),
        controls: ActionMap = ActionMap(
            {
                "KeyW": "ahead",
                "ArrowUp": "ahead",
                "KeyS": "astern",
                "ArrowDown": "astern",
                "KeyA": "left",
                "ArrowLeft": "left",
                "KeyD": "right",
                "ArrowRight": "right",
                "KeyR": "reset",
                "KeyF": "focus",
                "Space": "pause",
                "KeyP": "pilot",
                "KeyT": "replay",
                "KeyM": "map",
                "Enter": "start",
                "KeyL": "leave",
                "Equal": "closer",
                "Minus": "farther",
            },
            buttons={
                0: "start",
                1: "leave",
                6: "astern",
                7: "ahead",
                8: "reset",
                9: "pause",
                12: "ahead",
                13: "astern",
                14: "left",
                15: "right",
            },
            sticks={0: ("left", "right"), 1: ("ahead", "astern")},
        );
    def open(gpu: FrameGraph, mute: bool);
    def place(id: str, now: Motion);
    def panel(width: int, height: int) -> Panel;
    def join(url: str, code: str);
    def regatta(room: Fleet);
    def leave;
    def draw(gpu: FrameGraph, present: bool = True);
    def seek(tick: int);
    def play(mode: str);
    def chime;
    def step;
    def poll(gpu: FrameGraph, elapsed: int);
    def valid(inputs: any) -> bool;
    def valid_pose(value: any) -> bool;
    def restore(value: any);
    def command(op: str, value: any);
    def compare(view: Inspector, take: any) -> dict[str, any];
    def state(view: Inspector) -> dict[str, any];
}

def play(flags: any);
def sail;
