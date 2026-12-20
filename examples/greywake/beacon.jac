"""Fly the Greywake headland, a coastal landscape illuminated by a low sun."""
import from engine.deferred { Mesh, Material, Camera, Sun, deferred }
import from engine.studio { Inspector }
import from engine.render { FrameGraph }
import from accel { kernel, tensor }
import from engine.shader { shader, Port, saturate }
import from engine.play { Clock, Tape }
import from engine.physics { Body }
import from jaclang.comptime { embed }
import from engine.audio { Mixer, Sound }
import math;
import time;
import sys;

comptime BELL: bytes = embed("sound/harbor.wav");

def coast_height(x: float, z: float) -> float;
def terrain(mesh: Mesh);
def ocean(mesh: Mesh);
def tower(mesh: Mesh);
def landscape(gpu: FrameGraph, course: list[Hoop]);
def signal(
    i: int,
    points: tensor[f32, _, 4],
    colors: tensor[f32, _, 4],
    bands: tensor[f32, _, 3],
    phase: f32,
    cleared: f32,
);
def swell(
    i: int,
    points: tensor[f32, _, 4],
    normals: tensor[f32, _, 4],
    colors: tensor[f32, _, 4],
    phase: f32,
);

obj Hoop {
    has name: str,
        x: float,
        y: float,
        z: float,
        radius: float = 2.1;
    def build(mesh: Mesh, ordinal: int, bands: list[f32]);
    def item -> dict[str, any];
}

obj Trial {
    has course: list[Hoop] = [
            Hoop("Jetty", 3.0, 4.3, -9.0),
            Hoop("Lantern", -2.0, 6.5, 10.0),
            Hoop("Narrows", 5.0, 4.0, 29.0),
            Hoop("North pass", 1.0, 7.2, 49.0),
        ],
        clock: Clock = Clock(),
        tape: Tape = Tape(capacity=36000),
        ship: Body = Body(0.0, 6.0, -30.0, 1.0, 0.32),
        hits: list[int] = [],
        mode: str = "Live";
    def move(input_frame: int);
    def auto_input -> int;
    def advance(input_frame: int);
    def seek(tick: int);
    def begin(mode: str);
    def objective -> str;
    def path -> list[dict[str, any]];
}

obj Flight {
    has camera: Camera = Camera(0.0, 8.4, -30.0, pitch=-0.095),
        sun: Sun = Sun(
            azimuth=0.42,
            elevation=0.195,
            power=8.0,
            green=0.67,
            blue=0.365,
            haze=0.005,
            radius=82.0,
        ),
        selected: str = "Lighting",
        mode: str = "Approach",
        dragging: bool = False,
        last_x: float = 0.0,
        last_y: float = 0.0,
        race: Trial = Trial(),
        space: bool = False,
        enter: bool = False,
        last_title: str = "",
        take: bool = False,
        audio: Mixer = Mixer(voices=4),
        bell: int = -1,
        comparison: any = None;
    def valid(frames: any) -> bool;
    def load(frames: any, tick: int);
    def command(op: str, value: any);
    def pose -> dict[str, any];
    def follow;
    def chime(previous: int);
    def draw(gpu: FrameGraph, present: bool = True);
    def state(view: Inspector) -> dict[str, any];
    def update(gpu: FrameGraph, ns: int);
}

def run;

with entry:__main__ {
    run();
}
