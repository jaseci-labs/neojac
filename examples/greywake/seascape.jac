"""JacGame sky radiance and wave reflection shared by Vulkan and WebGPU."""
import math;
import from accel { tensor, kernel }
import from jacgame.render { FramePlan, WebGraph, FrameGraph }
import from jacgame.shader { shader, Port, saturate, Lookup }

def ease(t: f32) -> f32;
def dome(
    i: int,
    corners: tensor[f32, _, 2],
    clip: tensor[f32, _, 4],
    beam: tensor[f32, _, 3],
    cy: f32,
    sy: f32,
    cp: f32,
    sp: f32,
    fx: f32,
    fy: f32,
);
def sunset(i: int, beam: tensor[f32, _, 3], color: tensor[f32, _, 4]);
def swell(
    i: int,
    grid: tensor[f32, _, 2],
    clip: tensor[f32, _, 4],
    world: tensor[f32, _, 3],
    eye_x: f32,
    eye_y: f32,
    eye_z: f32,
    cy: f32,
    sy: f32,
    cp: f32,
    sp: f32,
    fx: f32,
    fy: f32,
    seconds: f32,
    sea_x: f32,
    sea_z: f32,
);
def reflection(
    i: int,
    world: tensor[f32, _, 3],
    color: tensor[f32, _, 4],
    eye_x: f32,
    eye_y: f32,
    eye_z: f32,
    seconds: f32,
);
def view_ports(first: int, stop: int) -> list[Port];
def coast(plan: FramePlan);
def pose_vertex(
    i: int,
    vertices: tensor[f32, _, 4],
    normals: tensor[f32, _, 4],
    colors: tensor[f32, _, 4],
    row0: tensor[f32, _, 4],
    row1: tensor[f32, _, 4],
    row2: tensor[f32, _, 4],
    tint: tensor[f32, _, 4],
    clip: tensor[f32, _, 4],
    paint: tensor[f32, _, 4],
    eye_x: f32,
    eye_y: f32,
    eye_z: f32,
    cy: f32,
    sy: f32,
    cp: f32,
    sp: f32,
    fx: f32,
    fy: f32,
);
def enamel(i: int, paint: tensor[f32, _, 4], color: tensor[f32, _, 4]);
def edge_indices(triangles: list[int]) -> list[int];
def harbor(plan: FramePlan, scene: Models);
def cliff(
    i: int,
    grid: tensor[f32, _, 4],
    clip: tensor[f32, _, 4],
    paint: tensor[f32, _, 4],
    eye_x: f32,
    eye_y: f32,
    eye_z: f32,
    cy: f32,
    sy: f32,
    cp: f32,
    sp: f32,
    fx: f32,
    fy: f32,
    streaming: f32,
);
def landscape(plan: FramePlan, land: TerrainWindow);
def guide(
    i: int,
    points: tensor[f32, _, 3],
    clip: tensor[f32, _, 4],
    paint: tensor[f32, _, 4],
    eye_x: f32,
    eye_y: f32,
    eye_z: f32,
    cy: f32,
    sy: f32,
    cp: f32,
    sp: f32,
    fx: f32,
    fy: f32,
    bounds: f32,
);
def channel(plan: FramePlan, scene: Models, land: TerrainWindow);
