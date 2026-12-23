"""Simulate the optional flock in contiguous storage for both interactive players."""

struct Boid {
    has x: float,
        y: float,
        z: float,
        vx: float,
        vy: float,
        vz: float,
        ax: float,
        ay: float,
        az: float;
}

glob NUM_BOIDS: int = 256,
     BOID_VIEW2: float = 9.0,
     BOID_SEP2: float = 1.0,
     BOID_MAX_SPEED: float = 5.0,
     BOID_MIN_SPEED: float = 2.0;

def jsqrt(v: float) -> float;
def spawn_boid(w: &mut World) -> Boid;
def update_flock(flock: &mut list[Boid], step: float);
def new_flock(w: &mut World, enabled: bool) -> own list[Boid];
