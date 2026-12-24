"""Cube Shooter simulation shared by interactive play and the scripted benchmark."""
glob DEG2RAD: float = 0.017453292519943295;

def jcos(a: float) -> float;
def jsin(a: float) -> float;

obj World {
    has px: float = 0.0,
        py: float = 2.0,
        pz: float = 12.0,
        yaw: float = 0.0,
        pitch: float = 0.0,
        fire_cd: float = 0.0,
        world_t: float = 0.0,
        score: int = 0,
        shots: int = 0,
        rng: int = 987654321,
        tx: list[float] = [],
        ty: list[float] = [],
        tz: list[float] = [],
        tbase: list[float] = [],
        tphase: list[float] = [],
        talive: list[bool] = [],
        bpx: list[float] = [],
        bpy: list[float] = [],
        bpz: list[float] = [],
        bvx: list[float] = [],
        bvy: list[float] = [],
        bvz: list[float] = [],
        blife: list[float] = [];
}

def rand01(w: &mut World) -> float;
def rand_range(w: &mut World, lo: float, hi: float) -> float;
def respawn(w: &mut World, i: int);
def fire(w: &mut World);
def update_bullets(w: &mut World, step: float);
def bob_targets(w: &mut World);
def new_world -> own World;
def move(w: &mut World, step: float, yaw: float, pitch: float, forward: int, side: int);
def advance(w: &mut World, step: float, shooting: bool);
