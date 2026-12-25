"""The shared particle field, frame plan and shader stages."""
import math;
import from accel { tensor, kernel }
import from jacgame.shader { shader, Port }
import from jacgame.render { FramePlan }

glob COUNT: int = 1000003;
def orbit(i: int, dust: tensor[f32, _, 4], dt: f32);
def radiance(x: f32, rate: f32) -> f32;
def project(
    i: int,
    dust: tensor[f32, _, 4],
    pos: tensor[f32, _, 4],
    tint: tensor[f32, _, 4],
    yaw_x: f32,
    yaw_y: f32,
    pitch_x: f32,
    pitch_y: f32,
    zoom: f32,
    roll_x: f32,
    roll_y: f32,
    pixel_width: f32,
    pixel_height: f32,
);
def light(i: int, tint: tensor[f32, _, 4], color: tensor[f32, _, 4]);
def quad(
    i: int,
    triangle: tensor[f32, _, 2],
    pos: tensor[f32, _, 4],
    uv: tensor[f32, _, 2],
    pixel_width: f32,
    pixel_height: f32,
);
def corona(
    i: int,
    uv: tensor[f32, _, 2],
    color: tensor[f32, _, 4],
    pitch_y: f32,
    zoom: f32,
    roll_x: f32,
    roll_y: f32,
    phase: f32,
);
def cloud(n: int) -> list[f32];
def build(gpu: FramePlan);
