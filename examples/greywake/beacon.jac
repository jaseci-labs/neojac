"""Fly the Greywake headland, a coastal landscape illuminated by a low sun."""
import from jacgame.deferred { view_targets, Fog, Camera, Temporal, deferred }
import from jacgame.mesh { Mesh, Material }
import from jacgame.probes { Probes }
import from jacgame.studio { Inspector, mesh_item, joint_state }
import from jacgame.assets { MeshStream, cook, partition, import_gltf }
import from jacgame.streaming { DetailPlan, Clipmap }
import from jacgame.world { Hierarchy, Landscape }
import from jacgame.render { FrameGraph, FramePlan, Pass }
import from accel { kernel, tensor }
import from jacgame.shader { shader, Port, Shader, saturate }
import from jacgame.play { Clock, Tape, ActionMap }
import from jacgame.animation { Track, Transform, Clip, Skeleton }
import from jacgame.navigation { Build, NavMesh }

type Point = tuple[float, float];
import from jacgame.physics { Body }
import from jacgame.dynamics { World, Shape, Motion }
import from jaclang.comptime { embed }
import from jacgame.scenefile { parse_scene }
import from jacgame.objects { Lamp, Objects, POINTS, NORMALS, COLORS, ATTRIBUTES }
import from jacgame.layout { shell }
import from jacgame.camera { Viewfinder }
import from jacgame.editor { SCENE_COMMANDS }
import from jacgame.audio { Mixer, Sound }
import from jacgame.network { Prediction, Snapshots }
import from jacgame.channel { Channel, Listener, connect }
import struct;
import argparse;
import math;
import time;
import sys;
import os;

comptime BELL: bytes = embed("sound/harbor.wav"),
         LIGHTHOUSE: bytes = embed("models/lighthouse.glb"),
         BEACON: bytes = embed("scenes/beacon.scene");

def beacon_yard -> Yard;
def build_hoop -> Mesh;
def grid_coordinate(index: int, core: int, step: float, growth: float) -> float;
def terrain(mesh: Mesh);
def ocean(mesh: Mesh);
glob DEPTH_CULLING: bool = os.environ.get("GREYWAKE_OCCLUSION", "") == "1",
     STILL_SAMPLES: int = 4,
     SEA_CELLS: int = 448,
     PARTS: list[str] = ["Ocean", "Headland", "Lighthouse", "Sailboat", "Buoy"],
     WAVE_TRAVEL: float = 0.232,
     TREE_RANGE: float = 48.0,
     TREE_LEAD: float = 3.0,
     CANOPY_PIXELS: float = 14.0;

obj Tree {
    has x: float,
        y: float,
        z: float,
        height: float,
        leaf: Material;
}

obj Grove {
    has name: str,
        trees: list[Tree] = [];
    def center -> tuple[float, float, float];
    def radius -> float;
    def model(far: bool) -> Mesh;
    def frame -> Camera;
}

obj Stand {
    has name: str,
        groves: list[Grove] = [];
    def model -> Mesh;
    def error -> float;
}

def stands(groves: dict[str, Grove]) -> dict[str, Stand];
def forest -> dict[str, Grove];
def bake(path: str);
def model(name: str) -> Mesh;
def wave(
    x: f32,
    z: f32,
    t: f32,
    sx: f32,
    sz: f32,
    h: f32,
    dx: f32,
    dz: f32,
    kx: f32,
    kz: f32,
    amplitude: f32,
    initial: f32,
) -> f32;
def spectrum(x: f32, z: f32, t: f32, sx: f32, sz: f32, h: f32, dx: f32, dz: f32) -> f32;
def waterline(x: f32, z: f32, phase: f32) -> f32;
def launch -> Mesh;
def marker -> Mesh;

obj Mooring {
    has place: tuple[float, float, float],
        rope: float,
        scene: World = World(capacity=1),
        body: int = 0,
        states: list[Motion] = [];
    def sample(position: float, hz: int) -> Motion;
}

def sail(
    mesh: Mesh,
    weights: list[list[tuple[int, float]]],
    width: float,
    height: float,
    main: bool,
);

def trim_clip -> Clip;

obj Patrol {
    has waypoints: list[Point] = [],
        lengths: list[float] = [],
        total: float = 0.0,
        faces: int = 0,
        rig: Skeleton = Skeleton([
            ("Hull", -1, Transform()),
            ("Main", 0, Transform(0.0, 0.74, 0.0)),
            ("Jib", 0, Transform(0.0, 0.74, 0.0)),
        ]),
        trim: Clip = trim_clip();
    def local_pose(seconds: float) -> list[Transform];
    def bend(objects: Objects, seconds: float);
    def chart;
    def position(along: float) -> Point;
    def pose(seconds: float) -> Transform;
}

def signal(
    i: int,
    points: tensor[f32, _, 4],
    colors: tensor[f32, _, 4],
    bands: tensor[f32, _, 3],
    phase: f32,
);
def swell(
    i: int,
    points: tensor[f32, _, 4],
    normals: tensor[f32, _, 4],
    colors: tensor[f32, _, 4],
    bed: tensor[f32, _, 3],
    phase: f32,
);

obj Tour {
    has path: Track = Track(
            [0.0, 150.0, 300.0, 420.0, 555.0, 720.0],
            [
                [-2.2, 1.5, -28.0, 0.04, 0.10, 1.02],
                [-4.1, 2.7, -15.0, -0.12, 0.19, 1.04],
                [-3.8, 8.2, -8.1, -0.56, 0.28, 1.06],
                [-5.2, 13.9, -4.3, -0.76, 0.01, 0.89],
                [0.5, 18.0, -7.0, -0.57, -0.24, 0.97],
                [9.4, 24.0, -21.0, -0.23, -0.44, 1.05],
            ],
        ),
        elapsed_ns: int = 0,
        saved_mode: str = "",
        saved_camera: Camera = Camera(0.0, 0.0, 0.0),
        origin: float = -1.0;
    def end -> int;
    def position(hz: int) -> float;
    def view(at: float) -> Camera;
    def sample(at: float) -> Camera;
    def advance(ns: int, hz: int) -> Camera;
    def tracks -> list[dict[str, any]];
}

glob INPUT: struct.Struct = struct.Struct("!4sqI"),
     REPLY: struct.Struct = struct.Struct("!4sBiq"),
     PILOT: struct.Struct = struct.Struct("!I6d8I");

obj Flyer {
    has tick: int,
        body: Body,
        hits: list[int];
    def encode -> bytes;
    static def decode(data: bytes, offset: int) -> Flyer;
}

obj Lane {
    has wire: Channel,
        trial: AirRace,
        heard: float = 0.0,
        stamp: int = 0,
        sent: int = 0,
        held: int = 13,
        pending: dict[int, int] = {};
    def input(packet: bytes, now: float);
    def step(now: float);
    def publish(number: int, tick: int, other: Lane);
}

obj Duel {
    has prediction: Prediction,
        pilot: bool,
        wire: Channel | None = None,
        lane: int = 0,
        tick: int = -181,
        phase: str = "Lobby",
        latency: int = 0,
        heard: int = 0,
        last_send: int = 0,
        clock: Clock = Clock(),
        samples: Snapshots = Snapshots(),
        rival: Flyer = Flyer(0, Body(0.0, 6.0, -30.0, 1.0, 0.32), []);
    def apply(race: AirRace, packet: bytes, now: int);
    def update(race: AirRace, controls: int, ns: int);
    def visible(camera: Camera, pose: Transform, radius: float) -> bool;
    def pose -> Transform;
    def target(race: AirRace) -> str;
    def info(race: AirRace) -> dict[str, any];
    def close;
}

def race_end(a: list[int], b: list[int], gates: int) -> int;
def host(address: str, port: int);
def serve_race(listener: Listener);
def glider -> Mesh;

def valid_camera(value: any) -> bool;

def preset(name: str) -> Camera;

obj Flight {
    has yard: Yard = beacon_yard(),
        camera: Camera = preset("Approach"),
        finder: Viewfinder = Viewfinder(),
        history: Temporal = Temporal(),
        assets: list[dict[str, any]] = [],
        groves: dict[str, Grove] = {},
        woodland: dict[str, Stand] = {},
        canopy: DetailPlan = DetailPlan(),
        trees: Landscape | None = None,
        rocks: Clipmap | None = None,
        duel: Duel | None = None,
        rival_radius: float = 0.0,
        selected: str = "Lighting",
        mode: str = "Approach",
        dragging: bool = False,
        last_x: float = 0.0,
        last_y: float = 0.0,
        race: AirRace postinit,
        tour: Tour = Tour(),
        patrol: Patrol = Patrol(),
        objects: Objects = Objects(),
        modifiers: list[tuple[str, int, Shader]] = [],
        buoy: Mooring postinit,
        controls: ActionMap = ActionMap(
            keys={
                "Enter": "launch",
                "Space": "pause",
                "KeyR": "home",
                "KeyL": "leave",
                "KeyA": "left",
                "KeyD": "right",
                "KeyQ": "descend",
                "KeyE": "climb",
                "KeyW": "forward",
                "KeyS": "reverse",
                "ShiftLeft": "boost",
                "ArrowRight": "pan right",
                "ArrowLeft": "pan left",
                "ArrowUp": "tilt up",
                "ArrowDown": "tilt down",
            },
            buttons={
                0: "launch",
                4: "descend",
                5: "climb",
                8: "home",
                9: "pause",
                10: "boost",
                12: "forward",
                13: "reverse",
                14: "left",
                15: "right",
            },
            sticks={
                0: ("left", "right"),
                1: ("forward", "reverse"),
                2: ("pan left", "pan right"),
                3: ("tilt up", "tilt down"),
            },
        ),
        last_title: str = "",
        take: bool = False,
        audio: Mixer = Mixer(voices=4),
        bell: int = -1,
        comparison: any = None;
    def postinit;
    def arrange;
    def plant;
    def stock(assets: str);
    def model(name: str, pack: MeshStream | None) -> Mesh;
    def groves_in(pack: MeshStream | None);
    def canopies(pack: MeshStream | None);
    def dye(shape: str, ahead: int);
    def tide(sea: Mesh);
    def install(gpu: FramePlan);
    def section(name: str) -> list[str];
    def focus_rock(settle: bool);
    def load(frames: any, tick: int);
    def commands -> list[str];
    def command(op: str, value: any);
    def cue(at: float, play: bool);
    def position -> float;
    def leave_tour;
    def moment -> int;
    def pose -> dict[str, any];
    def eye -> Camera;
    def follow;
    def chime(previous: int);
    def omitted(height: int) -> set[str];
    def animate(gpu: FramePlan) -> dict[str, float];
    def directions -> dict[str, str];
    def direction(notes: dict[str, str], task: str) -> str;
    def draw(gpu: FrameGraph, present: bool = True);
    def state(view: Inspector) -> dict[str, any];
    def thrust -> int;
    def update(gpu: FrameGraph, ns: int);
}

obj Options {
    has width: int,
        height: int,
        assets: str = "",
        mute: bool = False,
        host: str = "",
        port: int = 0,
        join: str = "",
        pilot: bool = False,
        cook_path: str = "",
        capture: str = "",
        sequence: str = "",
        first: int = 0,
        last_tick: int = 0,
        stride: int = 1;
}

def options(args: list[str]) -> Options;
def export_frames(flags: Options);

def run;
