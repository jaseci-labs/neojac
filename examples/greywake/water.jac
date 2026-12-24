"""Wave support, drag and propeller loads at the launch and cargo waterlines."""
import math;

obj Pontoon {
    has lateral: float,
        longitudinal: float,
        x: float = 0.0,
        y: float = 0.0,
        z: float = 0.0,
        rate: float = 0.0;
    def place(
        x: float,
        y: float,
        z: float,
        qx: float,
        qy: float,
        qz: float,
        qw: float,
        vy: float,
        spin_x: float,
        spin_z: float,
    );
    def immersion(surface: float, draft: float, travel: float) -> float;
    def lift(
        surface: float,
        mass: float,
        gravity: float,
        draft: float,
        stiffness: float,
        damping: float,
        limit: float,
    ) -> float;
}

obj Hull {
    has points: list[Pontoon] = [],
        forces: list[float] = [],
        wet: float = 0.0,
        thrust_x: float = 0.0,
        thrust_z: float = 0.0,
        torque: float = 0.0;
    def init(half_width: float, half_length: float);
    def sample(
        x: float,
        y: float,
        z: float,
        qx: float,
        qy: float,
        qz: float,
        qw: float,
        vy: float,
        spin_x: float,
        spin_z: float,
        mass: float,
        seconds: float,
    );
    def drive(
        turn: int,
        power: int,
        angle: float,
        vx: float,
        vz: float,
        spin: float,
        mass: float,
    );
}

def heading(qx: float, qy: float, qz: float, qw: float) -> float;
def wave(x: float, z: float, seconds: float) -> float;
