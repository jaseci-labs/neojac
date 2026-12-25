use std::ffi::c_void;
use std::ptr::NonNull;

#[link(name = "cubeview")]
unsafe extern "C" {
    fn cube_open() -> *mut c_void;
    fn cube_close(view: *mut c_void) -> i64;
    fn cube_flock(view: *mut c_void) -> i64;
    fn cube_step(view: *mut c_void) -> f64;
    fn cube_key(view: *mut c_void, key: i64) -> i64;
    fn cube_yaw(view: *mut c_void) -> f64;
    fn cube_pitch(view: *mut c_void) -> f64;
    fn cube_box(view: *mut c_void, x: f64, y: f64, z: f64, size: f64, color: i64);
    fn cube_trail(view: *mut c_void, x: f64, y: f64, z: f64, vx: f64, vy: f64, vz: f64);
    fn cube_present(view: *mut c_void, x: f64, y: f64, z: f64, yaw: f64, pitch: f64, score: i64) -> i64;
}

struct View(NonNull<c_void>);

impl View {
    fn open() -> Self {
        Self(NonNull::new(unsafe { cube_open() }).expect("Could not open Cube Shooter"))
    }

    fn held(&self, key: i64) -> bool {
        unsafe { cube_key(self.0.as_ptr(), key) != 0 }
    }
}

impl Drop for View {
    fn drop(&mut self) {
        assert_ne!(unsafe { cube_close(self.0.as_ptr()) }, 0, "Could not finish Cube Shooter");
    }
}

const KEY_W: i64 = 87;
const KEY_A: i64 = 65;
const KEY_S: i64 = 83;
const KEY_D: i64 = 68;
const KEY_SPACE: i64 = 32;
const KEY_RIGHT: i64 = 262;
const KEY_LEFT: i64 = 263;
const KEY_DOWN: i64 = 264;
const KEY_UP: i64 = 265;
const DEG2RAD: f64 = 0.017453292519943295;

/// Player / world state. The Jac and C twins keep these as module globals;
/// Rust holds them in one struct passed by `&mut` instead of `static mut`.
struct Game {
    px: f64,
    py: f64,
    pz: f64,
    yaw: f64,
    pitch: f64,
    fire_cd: f64,
    world_t: f64,
    score: i32,
    rng: i64,
}

#[derive(Clone, Copy)]
struct Target {
    x: f64,
    y: f64,
    z: f64,
    base_y: f64,
    phase: f64,
    alive: bool,
}

#[derive(Clone, Copy)]
struct Bullet {
    x: f64,
    y: f64,
    z: f64,
    vx: f64,
    vy: f64,
    vz: f64,
    life: f64,
}

/// One member of the flock: position, velocity, and the acceleration the
/// steering pass computes for it before the integration pass applies it.
#[derive(Clone, Copy)]
struct Boid {
    x: f64,
    y: f64,
    z: f64,
    vx: f64,
    vy: f64,
    vz: f64,
    ax: f64,
    ay: f64,
    az: f64,
}

// Flock size and steering radii (mirrors the Jac globals). Every boid looks at
// every other boid each frame: NUM_BOIDS * NUM_BOIDS neighbour tests of pure
// arithmetic - the part of the frame that runs in the Rust simulation.
const NUM_BOIDS: usize = 256;
const BOID_VIEW2: f64 = 9.0;
const BOID_SEP2: f64 = 1.0;
const BOID_MAX_SPEED: f64 = 5.0;
const BOID_MIN_SPEED: f64 = 2.0;

/// Square root by Newton's method (12 fixed iterations, so no libm is needed).
fn jsqrt(v: f64) -> f64 {
    if v <= 0.0 {
        return 0.0;
    }
    let mut g = if v > 1.0 { v } else { 1.0 };
    let mut k = 0;
    while k < 12 {
        g = 0.5 * (g + v / g);
        k += 1;
    }
    g
}

/// Steer every boid by separation, alignment and cohesion over the neighbours
/// within its view radius (an all-pairs pass), then integrate with a speed clamp.
fn update_flock(flock: &mut [Boid], step: f64) {
    let n = flock.len();
    let mut i = 0;
    while i < n {
        let (bx, by, bz, bvx, bvy, bvz) =
            (flock[i].x, flock[i].y, flock[i].z, flock[i].vx, flock[i].vy, flock[i].vz);
        let mut cnt: i32 = 0;
        let (mut cx, mut cy, mut cz) = (0.0f64, 0.0f64, 0.0f64);
        let (mut avx, mut avy, mut avz) = (0.0f64, 0.0f64, 0.0f64);
        let (mut sx, mut sy, mut sz) = (0.0f64, 0.0f64, 0.0f64);
        let mut j = 0;
        while j < n {
            if j != i {
                let o = &flock[j];
                let dx = o.x - bx;
                let dy = o.y - by;
                let dz = o.z - bz;
                let d2 = dx * dx + dy * dy + dz * dz;
                if d2 < BOID_VIEW2 {
                    cnt += 1;
                    cx += o.x;
                    cy += o.y;
                    cz += o.z;
                    avx += o.vx;
                    avy += o.vy;
                    avz += o.vz;
                    if d2 < BOID_SEP2 {
                        let inv = 1.0 / (d2 + 0.01);
                        sx -= dx * inv;
                        sy -= dy * inv;
                        sz -= dz * inv;
                    }
                }
            }
            j += 1;
        }
        let (mut ax, mut ay, mut az) = (0.0f64, 0.0f64, 0.0f64);
        if cnt > 0 {
            let fc = cnt as f64;
            ax = (cx / fc - bx) * 0.6 + (avx / fc - bvx) * 0.9 + sx * 1.5;
            ay = (cy / fc - by) * 0.6 + (avy / fc - bvy) * 0.9 + sy * 1.5;
            az = (cz / fc - bz) * 0.6 + (avz / fc - bvz) * 0.9 + sz * 1.5;
        }
        let b = &mut flock[i];
        b.ax = ax - bx * 0.08;
        b.ay = ay + (4.0 - by) * 0.3;
        b.az = az - (bz + 5.0) * 0.08;
        i += 1;
    }
    for b in flock.iter_mut() {
        b.vx += b.ax * step;
        b.vy += b.ay * step;
        b.vz += b.az * step;
        let s2 = b.vx * b.vx + b.vy * b.vy + b.vz * b.vz;
        if s2 > BOID_MAX_SPEED * BOID_MAX_SPEED {
            let k = BOID_MAX_SPEED / jsqrt(s2);
            b.vx *= k;
            b.vy *= k;
            b.vz *= k;
        } else if s2 > 0.0 && s2 < BOID_MIN_SPEED * BOID_MIN_SPEED {
            let k = BOID_MIN_SPEED / jsqrt(s2);
            b.vx *= k;
            b.vy *= k;
            b.vz *= k;
        }
        b.x += b.vx * step;
        b.y += b.vy * step;
        b.z += b.vz * step;
    }
}

/// Draw each boid as a short streak trailing back along its velocity.
fn draw_flock(view: &View, flock: &[Boid]) {
    for b in flock {
        unsafe { cube_trail(view.0.as_ptr(), b.x, b.y, b.z, b.vx, b.vy, b.vz) };
    }
}

/// cos via range-reduced Taylor series (good to ~1e-4 on the reduced range).
fn jcos(a_in: f64) -> f64 {
    let twopi = 6.283185307179586;
    let pi = 3.141592653589793;
    let mut a = a_in;
    while a > pi {
        a -= twopi;
    }
    while a < -pi {
        a += twopi;
    }
    let x2 = a * a;
    let x4 = x2 * x2;
    let x6 = x4 * x2;
    let x8 = x4 * x4;
    let x10 = x8 * x2;
    let x12 = x8 * x4;
    1.0 - x2 / 2.0 + x4 / 24.0 - x6 / 720.0 + x8 / 40320.0 - x10 / 3628800.0 + x12 / 479001600.0
}

/// sin(a) = cos(a - pi/2).
fn jsin(a: f64) -> f64 {
    jcos(a - 1.5707963267948796)
}

impl Game {
    /// Uniform pseudo-random float in [0, 1) via a 31-bit LCG.
    fn rand01(&mut self) -> f64 {
        self.rng = (self.rng * 1103515245 + 12345) % 2147483648;
        self.rng as f64 / 2147483648.0
    }

    /// Random float in [lo, hi).
    fn rand_range(&mut self, lo: f64, hi: f64) -> f64 {
        lo + self.rand01() * (hi - lo)
    }

    /// A boid at a random spot over the arena with a random heading.
    fn spawn_boid(&mut self) -> Boid {
        let x = self.rand_range(-12.0, 12.0);
        let y = self.rand_range(1.0, 7.0);
        let z = self.rand_range(-14.0, 4.0);
        let vx = self.rand_range(-2.0, 2.0);
        let vy = self.rand_range(-0.5, 0.5);
        let vz = self.rand_range(-2.0, 2.0);
        Boid { x, y, z, vx, vy, vz, ax: 0.0, ay: 0.0, az: 0.0 }
    }

    /// (Re)place a target somewhere in the arena in front of the player.
    fn respawn(&mut self, t: &mut Target) {
        t.x = self.rand_range(-14.0, 14.0);
        t.base_y = self.rand_range(1.0, 5.0);
        t.z = self.rand_range(-16.0, 2.0);
        t.phase = self.rand_range(0.0, 6.28);
        t.y = t.base_y;
        t.alive = true;
    }

    /// Fire a bullet from the eye along the current aim, reusing a dead pool slot.
    fn fire(&self, bullets: &mut [Bullet]) {
        let yaw_r = self.yaw * DEG2RAD;
        let pitch_r = self.pitch * DEG2RAD;
        let cp = jcos(pitch_r);
        let dx = -jsin(yaw_r) * cp;
        let dy = jsin(pitch_r);
        let dz = -jcos(yaw_r) * cp;
        let speed = 40.0;
        for b in bullets.iter_mut() {
            if b.life <= 0.0 {
                b.x = self.px;
                b.y = self.py;
                b.z = self.pz;
                b.vx = dx * speed;
                b.vy = dy * speed;
                b.vz = dz * speed;
                b.life = 2.0;
                return;
            }
        }
    }

    /// Advance bullets, resolve hits against targets, and tally score.
    fn update_bullets(&mut self, bullets: &mut [Bullet], targets: &mut [Target], step: f64) {
        for b in bullets.iter_mut() {
            if b.life > 0.0 {
                b.x += b.vx * step;
                b.y += b.vy * step;
                b.z += b.vz * step;
                b.life -= step;
                for t in targets.iter_mut() {
                    if t.alive {
                        let ddx = b.x - t.x;
                        let ddy = b.y - t.y;
                        let ddz = b.z - t.z;
                        if ddx * ddx + ddy * ddy + ddz * ddz < 1.4 {
                            t.alive = false;
                            b.life = 0.0;
                            self.score += 1;
                            self.respawn(t);
                        }
                    }
                }
            }
        }
    }

    /// Read keyboard + mouse and update camera orientation + position this frame.
    fn handle_input(&mut self, view: &View, step: f64) {
        let turn = 90.0 * step;
        if view.held(KEY_LEFT) {
            self.yaw += turn;
        }
        if view.held(KEY_RIGHT) {
            self.yaw -= turn;
        }
        if view.held(KEY_UP) {
            self.pitch += turn;
        }
        if view.held(KEY_DOWN) {
            self.pitch -= turn;
        }

        self.yaw += unsafe { cube_yaw(view.0.as_ptr()) };
        self.pitch += unsafe { cube_pitch(view.0.as_ptr()) };
        if self.pitch > 85.0 {
            self.pitch = 85.0;
        }
        if self.pitch < -85.0 {
            self.pitch = -85.0;
        }

        let yaw_r = self.yaw * DEG2RAD;
        let fwd_x = -jsin(yaw_r);
        let fwd_z = -jcos(yaw_r);
        let rgt_x = jcos(yaw_r);
        let rgt_z = -jsin(yaw_r);
        let mv = 8.0 * step;
        if view.held(KEY_W) {
            self.px += fwd_x * mv;
            self.pz += fwd_z * mv;
        }
        if view.held(KEY_S) {
            self.px -= fwd_x * mv;
            self.pz -= fwd_z * mv;
        }
        if view.held(KEY_D) {
            self.px += rgt_x * mv;
            self.pz += rgt_z * mv;
        }
        if view.held(KEY_A) {
            self.px -= rgt_x * mv;
            self.pz -= rgt_z * mv;
        }
    }
}

const NUM_TARGETS: usize = 7;
const NUM_BULLETS: usize = 24;

fn main() {
    let mut g = Game {
        px: 0.0,
        py: 2.0,
        pz: 12.0,
        yaw: 0.0,
        pitch: 0.0,
        fire_cd: 0.0,
        world_t: 0.0,
        score: 0,
        rng: 987654321,
    };

    let mut targets = [Target { x: 0.0, y: 0.0, z: 0.0, base_y: 0.0, phase: 0.0, alive: false }; NUM_TARGETS];
    let mut bullets = [Bullet { x: 0.0, y: 0.0, z: 0.0, vx: 0.0, vy: 0.0, vz: 0.0, life: 0.0 }; NUM_BULLETS];

    let view = View::open();
    for t in targets.iter_mut() {
        g.respawn(t);
    }

    let flock_on = unsafe { cube_flock(view.0.as_ptr()) != 0 };
    let mut flock = [Boid { x: 0.0, y: 0.0, z: 0.0, vx: 0.0, vy: 0.0, vz: 0.0, ax: 0.0, ay: 0.0, az: 0.0 }; NUM_BOIDS];
    if flock_on {
        for b in flock.iter_mut() {
            *b = g.spawn_boid();
        }
    }

    loop {
        let step = unsafe { cube_step(view.0.as_ptr()) };
        if step < 0.0 {
            break;
        }
        assert!(step > 0.0, "Frame polling failed");
        g.world_t += step;
        g.handle_input(&view, step);
        g.fire_cd -= step;
        if view.held(KEY_SPACE) && g.fire_cd <= 0.0 {
            g.fire(&mut bullets);
            g.fire_cd = 0.14;
        }
        g.update_bullets(&mut bullets, &mut targets, step);

        for t in targets.iter_mut() {
            t.y = t.base_y + 0.4 * jsin(g.world_t * 1.5 + t.phase);
        }
        if flock_on {
            update_flock(&mut flock, step);
        }

        for t in targets.iter() {
            if t.alive {
                unsafe { cube_box(view.0.as_ptr(), t.x, t.y, t.z, 1.4, 0xeb503cff) };
            }
        }

        for b in bullets.iter() {
            if b.life > 0.0 {
                unsafe { cube_box(view.0.as_ptr(), b.x, b.y, b.z, 0.22, 0xfadc5aff) };
            }
        }
        if flock_on {
            draw_flock(&view, &flock);
        }

        let ok = unsafe { cube_present(view.0.as_ptr(), g.px, g.py, g.pz, g.yaw, g.pitch, g.score.into()) };
        assert_ne!(ok, 0, "Presentation failed");
    }
}
