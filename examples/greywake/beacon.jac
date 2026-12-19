"""Fly the Greywake headland, a coastal landscape illuminated by a low sun."""
import from engine.deferred { Mesh, Material, Camera, Sun, deferred }
import from engine.studio { Inspector }
import from engine.render { FrameGraph }
import from accel { kernel, tensor }
import from engine.shader { shader, Port, saturate }
import math;
import time;
import sys;

def coast_height(x: float, z: float) -> float;
def terrain(mesh: Mesh);
def ocean(mesh: Mesh);
def tower(mesh: Mesh);
def landscape(gpu: FrameGraph);
def swell(
    i: int,
    points: tensor[f32, _, 4],
    normals: tensor[f32, _, 4],
    colors: tensor[f32, _, 4],
    phase: f32,
);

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
        playing: bool = True,
        step: bool = False,
        space: bool = False,
        tick: int = 0,
        elapsed: float = 0.0;
    def command(op: str, value: any);
    def pose -> dict[str, any];
    def draw(gpu: FrameGraph);
    def state(view: Inspector) -> dict[str, any];
    def update(gpu: FrameGraph, dt: float);
}

def run;

with entry:__main__ {
    run();
}
