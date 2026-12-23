# Cube Shooter

Move through a 3D arena and shoot the cubes. Each of four programs runs the
simulation in its own language. They share a JacGame renderer for the grid,
boxes, flock, crosshair and score. The Jac program imports `cubeview.view`.
C, Rust and Python call that module through the C ABI of `libcubeview`.

The interactive Jac game and the headless benchmark share `world.jac`
for movement, projectiles, target motion and scoring. The interactive
game also uses `swarm.jac` for the optional flock. Run `neojac test` here
to check flock motion against the Python simulation.

## Play

From this directory, on a Linux or macOS desktop with Vulkan support, run

```sh
./demo.sh --jac
./demo.sh --c --flock
./demo.sh --rust --1080p
./demo.sh --python
```

Set `NEOJAC` to the compiler's path if it isn't on your search path. The
script uses neojac's C compiler, Rust compiler and Python runtime. Products
go in `build/`. The default window is 960 × 600. Add `--1080p` for
1920 × 1080 or `--flock` to simulate 256 flocking agents.

| Control | Action |
| --- | --- |
| W, A, S, D | Move |
| Arrow keys | Aim |
| Click inside the window | Capture the mouse to aim |
| Tab | Switch mouse capture on or off |
| Space | Fire |
| F | Toggle fullscreen |
| Esc | Quit |

## Play in a browser

Run `neojac dev bullseye` here and open the printed URL in a browser
with WebGPU. Append `?flock=1` to include all 256 agents. To build the
server and player together, run `neojac build bullseye --program --release
-o build/bullseye` and start `./build/bullseye`.

The browser runs the Jac simulation in WebAssembly at 60 ticks per
second. It uses the same stage, camera projection and bitmap font as the
native game. The controls above apply in the browser except that Esc
releases browser capture or pauses play. Use P to pause or resume and R
to reset. If mouse capture is unavailable, aim with the arrow keys.

In JacGame Studio, open the `bullseye` app. Pause, advance a single
tick and capture the frame to check the boxes, grid and HUD. Reset
returns the camera to the start and clears the score and shot count.

## Measure a rendered game

```sh
./demo.sh --bench
BENCH_SECONDS=30 ./demo.sh --bench --1080p
```

The default command runs all four programs first without the flock and
then with it. Each window runs for eight seconds unless you set
`BENCH_SECONDS`. Leave the controls alone during the run. The benchmark
requests immediate presentation to run uncapped. A device that lacks that
mode cannot run this benchmark. Interactive play uses FIFO presentation.

To measure the same binaries several times, run `./demo.sh --build-bench`
once and `./demo.sh --run-bench` for each measurement. The build phase
works without a display. Keep `demo.sh`, `shooter.py` and `build/` together
on the measurement machine and point `NEOJAC` to the matching compiler
for the Python player.

Compare average FPS, peak FPS and frame count within a table. The cost
includes simulation, calls into the renderer and presentation. Window
size, device, driver and host load can all affect the result. Repeat the
runs on the same machine before drawing conclusions. The renderer also
prints frame interval percentiles in milliseconds and mean GPU times per
pass when timestamps are available.

## Compare Jac memory profiles without a display

```sh
./demo.sh --headless
HEADLESS_FRAMES=500000 ./demo.sh --headless
```

This builds the Jac simulation for `nogc`, `rc` and `managed`, drives
each for the same number of fixed 240 Hz ticks and checks that their final
digests agree. The default is 100,000 ticks. Frames per second here
measure simulation throughput alone.
