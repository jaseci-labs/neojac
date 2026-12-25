import ctypes
import sys
from ctypes import c_double, c_int64, c_void_p
from pathlib import Path

suffix = ".dylib" if sys.platform == "darwin" else ".so"
library = ctypes.CDLL(str(Path(__file__).resolve().parent / "build" / ("libcubeview" + suffix)))


def bind(name, result, *args):
    function = getattr(library, name)
    function.restype = result
    function.argtypes = args
    return function


cube_open = bind("cube_open", c_void_p)
cube_close = bind("cube_close", c_int64, c_void_p)
cube_step = bind("cube_step", c_double, c_void_p)
cube_key = bind("cube_key", c_int64, c_void_p, c_int64)
cube_flock = bind("cube_flock", c_int64, c_void_p)
cube_yaw = bind("cube_yaw", c_double, c_void_p)
cube_pitch = bind("cube_pitch", c_double, c_void_p)
cube_box = bind("cube_box", None, c_void_p, *([c_double] * 4), c_int64)
cube_trail = bind("cube_trail", None, c_void_p, *([c_double] * 6))
cube_present = bind("cube_present", c_int64, c_void_p, *([c_double] * 5), c_int64)

KEY_W = 87
KEY_A = 65
KEY_S = 83
KEY_D = 68
KEY_SPACE = 32
KEY_RIGHT = 262
KEY_LEFT = 263
KEY_DOWN = 264
KEY_UP = 265
DEG2RAD = 0.017453292519943295

px = 0.0
py = 2.0
pz = 12.0
yaw = 0.0
pitch = 0.0
fire_cd = 0.0
world_t = 0.0
score = 0
rng = 987654321


class Target:
    __slots__ = ("x", "y", "z", "base_y", "phase", "alive")

    def __init__(self):
        self.x = 0.0
        self.y = 0.0
        self.z = 0.0
        self.base_y = 0.0
        self.phase = 0.0
        self.alive = False


class Bullet:
    __slots__ = ("x", "y", "z", "vx", "vy", "vz", "life")

    def __init__(self):
        self.x = 0.0
        self.y = 0.0
        self.z = 0.0
        self.vx = 0.0
        self.vy = 0.0
        self.vz = 0.0
        self.life = 0.0


class Boid:
    """One member of the flock: position, velocity, and the acceleration the
    steering pass computes for it before the integration pass applies it."""

    __slots__ = ("x", "y", "z", "vx", "vy", "vz", "ax", "ay", "az")

    def __init__(self, x, y, z, vx, vy, vz):
        self.x = x
        self.y = y
        self.z = z
        self.vx = vx
        self.vy = vy
        self.vz = vz
        self.ax = 0.0
        self.ay = 0.0
        self.az = 0.0


# Flock size and steering radii (mirrors the Jac globals). Every boid looks at
# every other boid each frame: NUM_BOIDS * NUM_BOIDS neighbour tests of pure
# arithmetic - the part of the frame that runs in the Python simulation.
NUM_BOIDS = 256
BOID_VIEW2 = 9.0
BOID_SEP2 = 1.0
BOID_MAX_SPEED = 5.0
BOID_MIN_SPEED = 2.0


def jcos(a):
    twopi = 6.283185307179586
    pi = 3.141592653589793
    while a > pi:
        a -= twopi
    while a < -pi:
        a += twopi
    x2 = a * a
    x4 = x2 * x2
    x6 = x4 * x2
    x8 = x4 * x4
    x10 = x8 * x2
    x12 = x8 * x4
    return (
        1.0
        - x2 / 2.0
        + x4 / 24.0
        - x6 / 720.0
        + x8 / 40320.0
        - x10 / 3628800.0
        + x12 / 479001600.0
    )


def jsin(a):
    return jcos(a - 1.5707963267948796)


def rand01():
    global rng
    rng = (rng * 1103515245 + 12345) % 2147483648
    return rng / 2147483648.0


def rand_range(lo, hi):
    return lo + rand01() * (hi - lo)


def jsqrt(v):
    """Square root by Newton's method (12 fixed iterations, mirroring the twins)."""
    if v <= 0.0:
        return 0.0
    g = v if v > 1.0 else 1.0
    k = 0
    while k < 12:
        g = 0.5 * (g + v / g)
        k += 1
    return g


def spawn_boid():
    x = rand_range(-12.0, 12.0)
    y = rand_range(1.0, 7.0)
    z = rand_range(-14.0, 4.0)
    vx = rand_range(-2.0, 2.0)
    vy = rand_range(-0.5, 0.5)
    vz = rand_range(-2.0, 2.0)
    return Boid(x, y, z, vx, vy, vz)


def update_flock(flock, step):
    """Separation, alignment and cohesion over every pair, then integrate."""
    n = len(flock)
    i = 0
    while i < n:
        b = flock[i]
        cnt = 0
        cx = 0.0
        cy = 0.0
        cz = 0.0
        avx = 0.0
        avy = 0.0
        avz = 0.0
        sx = 0.0
        sy = 0.0
        sz = 0.0
        j = 0
        while j < n:
            if j != i:
                o = flock[j]
                dx = o.x - b.x
                dy = o.y - b.y
                dz = o.z - b.z
                d2 = dx * dx + dy * dy + dz * dz
                if d2 < BOID_VIEW2:
                    cnt += 1
                    cx += o.x
                    cy += o.y
                    cz += o.z
                    avx += o.vx
                    avy += o.vy
                    avz += o.vz
                    if d2 < BOID_SEP2:
                        inv = 1.0 / (d2 + 0.01)
                        sx -= dx * inv
                        sy -= dy * inv
                        sz -= dz * inv
            j += 1
        ax = 0.0
        ay = 0.0
        az = 0.0
        if cnt > 0:
            fc = float(cnt)
            ax = (cx / fc - b.x) * 0.6 + (avx / fc - b.vx) * 0.9 + sx * 1.5
            ay = (cy / fc - b.y) * 0.6 + (avy / fc - b.vy) * 0.9 + sy * 1.5
            az = (cz / fc - b.z) * 0.6 + (avz / fc - b.vz) * 0.9 + sz * 1.5
        b.ax = ax - b.x * 0.08
        b.ay = ay + (4.0 - b.y) * 0.3
        b.az = az - (b.z + 5.0) * 0.08
        i += 1
    i = 0
    while i < n:
        b = flock[i]
        b.vx += b.ax * step
        b.vy += b.ay * step
        b.vz += b.az * step
        s2 = b.vx * b.vx + b.vy * b.vy + b.vz * b.vz
        if s2 > BOID_MAX_SPEED * BOID_MAX_SPEED:
            k = BOID_MAX_SPEED / jsqrt(s2)
            b.vx *= k
            b.vy *= k
            b.vz *= k
        elif s2 > 0.0 and s2 < BOID_MIN_SPEED * BOID_MIN_SPEED:
            k = BOID_MIN_SPEED / jsqrt(s2)
            b.vx *= k
            b.vy *= k
            b.vz *= k
        b.x += b.vx * step
        b.y += b.vy * step
        b.z += b.vz * step
        i += 1


def draw_flock(view, flock):
    for b in flock:
        cube_trail(view, b.x, b.y, b.z, b.vx, b.vy, b.vz)


def respawn(t):
    t.x = rand_range(-14.0, 14.0)
    t.base_y = rand_range(1.0, 5.0)
    t.z = rand_range(-16.0, 2.0)
    t.phase = rand_range(0.0, 6.28)
    t.y = t.base_y
    t.alive = True


def fire(bullets):
    yaw_r = yaw * DEG2RAD
    pitch_r = pitch * DEG2RAD
    cp = jcos(pitch_r)
    dx = -jsin(yaw_r) * cp
    dy = jsin(pitch_r)
    dz = -jcos(yaw_r) * cp
    speed = 40.0
    for b in bullets:
        if b.life <= 0.0:
            b.x = px
            b.y = py
            b.z = pz
            b.vx = dx * speed
            b.vy = dy * speed
            b.vz = dz * speed
            b.life = 2.0
            return


def update_bullets(bullets, targets, step):
    global score
    for b in bullets:
        if b.life > 0.0:
            b.x += b.vx * step
            b.y += b.vy * step
            b.z += b.vz * step
            b.life -= step
            for t in targets:
                if t.alive:
                    ddx = b.x - t.x
                    ddy = b.y - t.y
                    ddz = b.z - t.z
                    if ddx * ddx + ddy * ddy + ddz * ddz < 1.4:
                        t.alive = False
                        b.life = 0.0
                        score += 1
                        respawn(t)


def handle_input(view, step):
    global yaw, pitch, px, pz
    turn = 90.0 * step
    if cube_key(view, KEY_LEFT):
        yaw += turn
    if cube_key(view, KEY_RIGHT):
        yaw -= turn
    if cube_key(view, KEY_UP):
        pitch += turn
    if cube_key(view, KEY_DOWN):
        pitch -= turn

    yaw += cube_yaw(view)
    pitch += cube_pitch(view)
    if pitch > 85.0:
        pitch = 85.0
    if pitch < -85.0:
        pitch = -85.0

    yaw_r = yaw * DEG2RAD
    fwd_x = -jsin(yaw_r)
    fwd_z = -jcos(yaw_r)
    rgt_x = jcos(yaw_r)
    rgt_z = -jsin(yaw_r)
    move = 8.0 * step
    if cube_key(view, KEY_W):
        px += fwd_x * move
        pz += fwd_z * move
    if cube_key(view, KEY_S):
        px -= fwd_x * move
        pz -= fwd_z * move
    if cube_key(view, KEY_D):
        px += rgt_x * move
        pz += rgt_z * move
    if cube_key(view, KEY_A):
        px -= rgt_x * move
        pz -= rgt_z * move


NUM_TARGETS = 7
NUM_BULLETS = 24


def run(view):
    global world_t, fire_cd
    targets = [Target() for _ in range(NUM_TARGETS)]
    bullets = [Bullet() for _ in range(NUM_BULLETS)]

    for t in targets:
        respawn(t)

    flock_on = cube_flock(view)
    flock = [spawn_boid() for _ in range(NUM_BOIDS)] if flock_on else []

    while True:
        step = cube_step(view)
        if step < 0:
            return
        if not step:
            raise RuntimeError("Frame polling failed")
        world_t += step
        handle_input(view, step)
        fire_cd -= step
        if cube_key(view, KEY_SPACE) and fire_cd <= 0.0:
            fire(bullets)
            fire_cd = 0.14
        update_bullets(bullets, targets, step)

        for t in targets:
            t.y = t.base_y + 0.4 * jsin(world_t * 1.5 + t.phase)
        if flock_on:
            update_flock(flock, step)

        for t in targets:
            if t.alive:
                cube_box(view, t.x, t.y, t.z, 1.4, 0xeb503cff)

        for b in bullets:
            if b.life > 0.0:
                cube_box(view, b.x, b.y, b.z, 0.22, 0xfadc5aff)
        if flock_on:
            draw_flock(view, flock)

        if not cube_present(view, px, py, pz, yaw, pitch, score):
            raise RuntimeError("Presentation failed")


if __name__ == "__main__":
    window = cube_open()
    if not window:
        raise RuntimeError("Could not open Cube Shooter")
    try:
        run(window)
    finally:
        if not cube_close(window):
            raise RuntimeError("Could not finish Cube Shooter")
