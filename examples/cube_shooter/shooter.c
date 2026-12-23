#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>

typedef struct CubeView CubeView;
extern CubeView *cube_open(void);
extern int64_t cube_close(CubeView *);
extern int64_t cube_flock(CubeView *);
extern double cube_step(CubeView *);
extern int64_t cube_key(CubeView *, int64_t);
extern double cube_yaw(CubeView *);
extern double cube_pitch(CubeView *);
extern void cube_box(CubeView *, double, double, double, double, int64_t);
extern void cube_trail(CubeView *, double, double, double, double, double, double);
extern int64_t cube_present(CubeView *, double, double, double, double, double, int64_t);

enum {
    KEY_W = 87,
    KEY_A = 65,
    KEY_S = 83,
    KEY_D = 68,
    KEY_SPACE = 32,
    KEY_RIGHT = 262,
    KEY_LEFT = 263,
    KEY_DOWN = 264,
    KEY_UP = 265,
};

static const double DEG2RAD = 0.017453292519943295;

static double px = 0.0;
static double py = 2.0;
static double pz = 12.0;
static double yaw = 0.0;
static double pitch = 0.0;
static double fire_cd = 0.0;
static double world_t = 0.0;
static int score = 0;
static int64_t rng = 987654321;

typedef struct {
    double x, y, z;
    double base_y;
    double phase;
    bool alive;
} Target;

typedef struct {
    double x, y, z;
    double vx, vy, vz;
    double life;
} Bullet;

// One member of the flock: its position, its velocity, and the acceleration
// the steering pass works out for it before the integration pass applies it.
typedef struct {
    double x, y, z;
    double vx, vy, vz;
    double ax, ay, az;
} Boid;

// The flock's size and its steering radii. Every boid looks at every other
// boid each frame: NUM_BOIDS * NUM_BOIDS neighbour tests of plain arithmetic,
// the part of a frame that runs in the C simulation.
#define NUM_BOIDS 256
static const double BOID_VIEW2 = 9.0;
static const double BOID_SEP2 = 1.0;
static const double BOID_MAX_SPEED = 5.0;
static const double BOID_MIN_SPEED = 2.0;

// cos by a range-reduced Taylor series, good to about 1e-4 on the reduced range.
static double jcos(double a) {
    const double twopi = 6.283185307179586;
    const double pi = 3.141592653589793;
    while (a > pi) {
        a -= twopi;
    }
    while (a < -pi) {
        a += twopi;
    }
    const double x2 = a * a;
    const double x4 = x2 * x2;
    const double x6 = x4 * x2;
    const double x8 = x4 * x4;
    const double x10 = x8 * x2;
    const double x12 = x8 * x4;
    return 1.0 - x2 / 2.0 + x4 / 24.0 - x6 / 720.0 + x8 / 40320.0 - x10 / 3628800.0 + x12 / 479001600.0;
}

// sin(a) is cos(a - pi/2).
static double jsin(double a) {
    return jcos(a - 1.5707963267948796);
}

// A uniform pseudo-random float in [0, 1), from a 31-bit LCG.
static double rand01(void) {
    rng = (rng * 1103515245 + 12345) % 2147483648;
    return (double)rng / 2147483648.0;
}

// A random float in [lo, hi).
static double rand_range(double lo, double hi) {
    return lo + rand01() * (hi - lo);
}

// A square root by Newton's method, twelve iterations, as every twin takes it.
static double jsqrt(double v) {
    if (v <= 0.0) {
        return 0.0;
    }
    double g = v > 1.0 ? v : 1.0;
    for (int k = 0; k < 12; k += 1) {
        g = 0.5 * (g + v / g);
    }
    return g;
}

// A boid at a random place over the arena, with a random heading.
static Boid spawn_boid(void) {
    const double x = rand_range(-12.0, 12.0);
    const double y = rand_range(1.0, 7.0);
    const double z = rand_range(-14.0, 4.0);
    const double vx = rand_range(-2.0, 2.0);
    const double vy = rand_range(-0.5, 0.5);
    const double vz = rand_range(-2.0, 2.0);
    return (Boid){.x = x, .y = y, .z = z, .vx = vx, .vy = vy, .vz = vz, .ax = 0.0, .ay = 0.0, .az = 0.0};
}

// Steer every boid by separation, alignment and cohesion over the neighbours
// in its view radius, a pass over every pair, then integrate with a speed
// clamp. Steering reads positions and velocities and writes accelerations
// only, so the result does not depend on the order the boids are visited in.
static void update_flock(Boid *flock, size_t n, double step) {
    for (size_t i = 0; i < n; i += 1) {
        Boid *b = &flock[i];
        int cnt = 0;
        double cx = 0.0;
        double cy = 0.0;
        double cz = 0.0;
        double avx = 0.0;
        double avy = 0.0;
        double avz = 0.0;
        double sx = 0.0;
        double sy = 0.0;
        double sz = 0.0;
        for (size_t j = 0; j < n; j += 1) {
            if (j != i) {
                const Boid *o = &flock[j];
                const double dx = o->x - b->x;
                const double dy = o->y - b->y;
                const double dz = o->z - b->z;
                const double d2 = dx * dx + dy * dy + dz * dz;
                if (d2 < BOID_VIEW2) {
                    cnt += 1;
                    cx += o->x;
                    cy += o->y;
                    cz += o->z;
                    avx += o->vx;
                    avy += o->vy;
                    avz += o->vz;
                    if (d2 < BOID_SEP2) {
                        const double inv = 1.0 / (d2 + 0.01);
                        sx -= dx * inv;
                        sy -= dy * inv;
                        sz -= dz * inv;
                    }
                }
            }
        }
        double ax = 0.0;
        double ay = 0.0;
        double az = 0.0;
        if (cnt > 0) {
            const double fc = (double)cnt;
            ax = (cx / fc - b->x) * 0.6 + (avx / fc - b->vx) * 0.9 + sx * 1.5;
            ay = (cy / fc - b->y) * 0.6 + (avy / fc - b->vy) * 0.9 + sy * 1.5;
            az = (cz / fc - b->z) * 0.6 + (avz / fc - b->vz) * 0.9 + sz * 1.5;
        }
        b->ax = ax - b->x * 0.08;
        b->ay = ay + (4.0 - b->y) * 0.3;
        b->az = az - (b->z + 5.0) * 0.08;
    }
    for (size_t i = 0; i < n; i += 1) {
        Boid *b = &flock[i];
        b->vx += b->ax * step;
        b->vy += b->ay * step;
        b->vz += b->az * step;
        const double s2 = b->vx * b->vx + b->vy * b->vy + b->vz * b->vz;
        if (s2 > BOID_MAX_SPEED * BOID_MAX_SPEED) {
            const double k = BOID_MAX_SPEED / jsqrt(s2);
            b->vx *= k;
            b->vy *= k;
            b->vz *= k;
        } else if (s2 > 0.0 && s2 < BOID_MIN_SPEED * BOID_MIN_SPEED) {
            const double k = BOID_MIN_SPEED / jsqrt(s2);
            b->vx *= k;
            b->vy *= k;
            b->vz *= k;
        }
        b->x += b->vx * step;
        b->y += b->vy * step;
        b->z += b->vz * step;
    }
}

// Draw each boid as a short streak trailing back along its velocity.
static void draw_flock(CubeView *view, const Boid *flock, size_t n) {
    for (size_t i = 0; i < n; ++i) {
        const Boid *b = &flock[i];
        cube_trail(view, b->x, b->y, b->z, b->vx, b->vy, b->vz);
    }
}

static void respawn(Target *t) {
    t->x = rand_range(-14.0, 14.0);
    t->base_y = rand_range(1.0, 5.0);
    t->z = rand_range(-16.0, 2.0);
    t->phase = rand_range(0.0, 6.28);
    t->y = t->base_y;
    t->alive = true;
}

// Fire a bullet from the eye along the aim, in a slot of the pool that is free.
static void fire(Bullet *bullets, size_t n) {
    const double yaw_r = yaw * DEG2RAD;
    const double pitch_r = pitch * DEG2RAD;
    const double cp = jcos(pitch_r);
    const double dx = -jsin(yaw_r) * cp;
    const double dy = jsin(pitch_r);
    const double dz = -jcos(yaw_r) * cp;
    const double speed = 40.0;
    for (size_t i = 0; i < n; i += 1) {
        Bullet *b = &bullets[i];
        if (b->life <= 0.0) {
            b->x = px;
            b->y = py;
            b->z = pz;
            b->vx = dx * speed;
            b->vy = dy * speed;
            b->vz = dz * speed;
            b->life = 2.0;
            return;
        }
    }
}

// Advance the bullets, resolve their hits against the targets, and keep score.
static void update_bullets(Bullet *bullets, size_t nb, Target *targets, size_t nt, double step) {
    for (size_t bi = 0; bi < nb; bi += 1) {
        Bullet *b = &bullets[bi];
        if (b->life > 0.0) {
            b->x += b->vx * step;
            b->y += b->vy * step;
            b->z += b->vz * step;
            b->life -= step;
            for (size_t ti = 0; ti < nt; ti += 1) {
                Target *t = &targets[ti];
                if (t->alive) {
                    const double ddx = b->x - t->x;
                    const double ddy = b->y - t->y;
                    const double ddz = b->z - t->z;
                    if (ddx * ddx + ddy * ddy + ddz * ddz < 1.4) {
                        t->alive = false;
                        b->life = 0.0;
                        score += 1;
                        respawn(t);
                    }
                }
            }
        }
    }
}

// Read the keyboard and the mouse, and move and turn the camera for this frame.
static void handle_input(CubeView *view, double step) {
    const double turn = 90.0 * step;
    if (cube_key(view, KEY_LEFT)) {
        yaw += turn;
    }
    if (cube_key(view, KEY_RIGHT)) {
        yaw -= turn;
    }
    if (cube_key(view, KEY_UP)) {
        pitch += turn;
    }
    if (cube_key(view, KEY_DOWN)) {
        pitch -= turn;
    }

    yaw += cube_yaw(view);
    pitch += cube_pitch(view);
    if (pitch > 85.0) {
        pitch = 85.0;
    }
    if (pitch < -85.0) {
        pitch = -85.0;
    }

    const double yaw_r = yaw * DEG2RAD;
    const double fwd_x = -jsin(yaw_r);
    const double fwd_z = -jcos(yaw_r);
    const double rgt_x = jcos(yaw_r);
    const double rgt_z = -jsin(yaw_r);
    const double move = 8.0 * step;
    if (cube_key(view, KEY_W)) {
        px += fwd_x * move;
        pz += fwd_z * move;
    }
    if (cube_key(view, KEY_S)) {
        px -= fwd_x * move;
        pz -= fwd_z * move;
    }
    if (cube_key(view, KEY_D)) {
        px += rgt_x * move;
        pz += rgt_z * move;
    }
    if (cube_key(view, KEY_A)) {
        px -= rgt_x * move;
        pz -= rgt_z * move;
    }
}

#define NUM_TARGETS 7
#define NUM_BULLETS 24

static Target targets[NUM_TARGETS];
static Bullet bullets[NUM_BULLETS];
static Boid flock[NUM_BOIDS];

int main(void) {
    CubeView *view = cube_open();
    if (!view)
        return EXIT_FAILURE;

    for (size_t i = 0; i < NUM_TARGETS; i += 1) {
        targets[i] = (Target){.x = 0.0, .y = 0.0, .z = 0.0, .base_y = 0.0, .phase = 0.0, .alive = false};
        respawn(&targets[i]);
    }

    for (size_t i = 0; i < NUM_BULLETS; i += 1) {
        bullets[i] = (Bullet){.x = 0.0, .y = 0.0, .z = 0.0, .vx = 0.0, .vy = 0.0, .vz = 0.0, .life = 0.0};
    }

    const bool flock_on = cube_flock(view);
    if (flock_on) {
        for (size_t i = 0; i < NUM_BOIDS; i += 1) {
            flock[i] = spawn_boid();
        }
    }

    bool success = true;
    for (;;) {
        const double step = cube_step(view);
        if (step <= 0.0) {
            success = step < 0.0;
            break;
        }
        world_t += step;
        handle_input(view, step);
        fire_cd -= step;
        if (cube_key(view, KEY_SPACE) && fire_cd <= 0.0) {
            fire(bullets, NUM_BULLETS);
            fire_cd = 0.14;
        }
        update_bullets(bullets, NUM_BULLETS, targets, NUM_TARGETS, step);

        for (size_t i = 0; i < NUM_TARGETS; i += 1) {
            Target *t = &targets[i];
            t->y = t->base_y + 0.4 * jsin(world_t * 1.5 + t->phase);
        }
        if (flock_on) {
            update_flock(flock, NUM_BOIDS, step);
        }

        for (size_t i = 0; i < NUM_TARGETS; i += 1) {
            const Target *t = &targets[i];
            if (t->alive) {
                cube_box(view, t->x, t->y, t->z, 1.4, 0xeb503cff);
            }
        }

        for (size_t i = 0; i < NUM_BULLETS; i += 1) {
            const Bullet *b = &bullets[i];
            if (b->life > 0.0) {
                cube_box(view, b->x, b->y, b->z, 0.22, 0xfadc5aff);
            }
        }
        if (flock_on) {
            draw_flock(view, flock, NUM_BOIDS);
        }

        if (!cube_present(view, px, py, pz, yaw, pitch, score)) {
            success = false;
            break;
        }
    }
    return cube_close(view) && success ? EXIT_SUCCESS : EXIT_FAILURE;
}
