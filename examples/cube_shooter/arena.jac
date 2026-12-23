"""Run Cube Shooter ticks in WebAssembly and expose one packed frame to WebGPU."""

obj Scene {
    has world: own World = new_world(),
        flock: own list[Boid] = [],
        data: own list[f32] = [];
}

def:pub `init(enabled: bool) -> own Scene;
def:pub shutdown(game: own Scene);
def:pub frame(
    game: &mut Scene,
    steps: int,
    dt: float,
    forward: int,
    side: int,
    turn: int,
    tilt: int,
    dx: float,
    dy: float,
    fire: bool,
) -> int;
def:pub score(game: &Scene) -> int;
def:pub shots(game: &Scene) -> int;
def:pub data_size(game: &Scene) -> int;
def box(data: &mut list[f32], x: float, y: float, z: float, size: float, color: int);
def pack(data: &mut list[f32], w: &World, flock: &list[Boid]);
