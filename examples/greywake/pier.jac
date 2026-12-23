"""The native harbor player, controls, animation and live Studio connection."""
import argparse;
import math;
import sys;
import time;
import from jaclang.comptime { embed }
import from jacgame.render { FrameGraph }
import from jacgame.studio { Inspector }
import from jacgame.play { Clock, ActionMap, Tape }
import from jacgame.audio { Mixer, Sound }

comptime BELL: bytes = embed("sound/harbor.wav");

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
        controls: ActionMap = ActionMap(
            {
                87: "ahead",
                265: "ahead",
                83: "astern",
                264: "astern",
                65: "left",
                263: "left",
                68: "right",
                262: "right",
                82: "reset",
                70: "focus",
                32: "pause",
                80: "pilot",
                84: "replay",
                77: "map",
                61: "closer",
                45: "farther",
            },
            buttons={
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
    def place(id: str, cargo: bool);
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

def sail;
