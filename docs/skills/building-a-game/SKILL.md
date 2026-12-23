---
name: building-a-game
description: Build a game with JacGame for native Vulkan and browser WebGPU, share simulation and rendering, and inspect play in JacGame Studio.
---
# Building a game

## When to use this

Use JacGame for a game, simulation, visualizer or level editor. Start with
original characters, art, levels and names. Choose a small playable loop and a
way to check it at a known tick before adding detail.

For a page of forms, lists and buttons use `pages-and-components`. For a
server use `building-an-app`.

## Start with a playable loop

Run the [paired native and browser examples](../../toolchain/code.md#jacgame-studio)
from the source checkout. A new project can import `WebGPU` from
`jacgame.webgpu` and `GameView` from `jacgame.gameview` directly.
Serve cooked frame plans from the native host with `jacgame.serving.WebScene`.

Use the same imports from `jacgame.play`, `jacgame.physics` and
`jacgame.camera` in both players. Put the clock, input tape, motion and
camera math in shared Jac modules. Keep `jacgame.render` on the native host.

1. For 2D, start with [Hold the Light](../../toolchain/code.md#a-2d-canvas).
   In `examples/starcatch`, run `neojac dev starcatch` for Vulkan or
   `neojac dev starlight` for WebGPU. Keep the game rules in a shared
   module like `drop.jac`. Use `art.jac` to draw a `Canvas`, install its
   `Layer` once and use `pixel_font()` to measure and draw labels. See
   `impl/source.impl.jac` for packing the same shapes as WebGPU tracks.
   Build a reusable `Path` outside the frame loop, then call
   `sky.fill(path, color)` after setting the transform.
   For sprites, bind a sheet or a previous target with `Layer(texture=4)`
   and pass the simulation tick to `sky.sprite()`. Use nearest sampling
   for pixel art. Keep the same sheet across a batch.
   Bracket a scrolling panel with `save()` and `restore()`. Call
   `clip(x, y, width, height)` before translating the panel contents.
   Call `reset()` before drawing, `layer.submit(gpu, sky)` after the last
   primitive and `gpu.frame({})` once per frame. Close the graph in
   `finally`.
2. For a first-person game, run `neojac dev rocket` in
   `examples/jaclang_org`. Follow `core/game` for the simulation, scene
   and standalone player and `core/site/game` for the Wasm and WebGPU
   entry points. In `examples/cube_shooter`, run `neojac dev bullseye` for
   WebGPU and `./demo.sh --jac` for native play. Compare `arena.jac` with
   `shooter.jac` to see two players sharing `world.jac` and `swarm.jac`.
   The same example includes a four-language benchmark and a headless run.
   Return the coroutine from a Studio command callback that advances a
   WebAssembly simulation so inspection waits for the new state.
3. Put what people place in a [scene file](../../toolchain/code.md#authoring-a-scene)
   and its behavior in components, as Beacon does in `examples/greywake` with
   `scenes/beacon.scene` and `yard.jac`. Edit it through `Editor` commands so
   Studio, an agent and a test all make the same undoable changes. Give the
   editor a `Layout` and each mesh's `shell`, and draw through a `Viewfinder`,
   so the person can pick and drag objects and the camera can show them your
   work ([the wire contract](../../toolchain/code.md#studio-wire-contract)). Keep play
   state in `Run`, never in the scene. After an edit, replay the input tape to
   the current tick.
4. Keep the simulation independent of the window. Advance a fixed clock
   and collect pressed actions until a tick consumes them. Clear held
   and pending input on blur. Test a quick click between ticks, a slow
   frame, pause and resume. Provide keyboard aiming if the browser
   declines pointer capture.
5. Install static geometry and shaders once. Update transforms and
   active instance counts in typed buffers. Check zero instances,
   capacity and resize. Read the current Wasm memory after simulation
   calls because growth can replace the buffer behind a typed view.
6. Run the same seed and inputs without a window and compare outcomes
   at fixed ticks. Play the release build on the target hardware.
   Record adapter, resolution, frame times, peak memory and GPU timings.

## Running a native game with a separate JacGame package

For a standalone native client, run `neojac build libjacgame` in the
`jacgame/` project. Copy the entire `dist/libjacgame-<platform>` directory
beside the game project as `installed`. Declare
`jacgame = { path = "../installed" }` under `[packages]` in the game's
`jac.toml`. Match the producer's compiler ABI and target. Import the
services you need, for example `import from jacgame.play { Clock, Tape }`.

Build the game with `--program --explain`. Verify its JacGame units say
`took package`, then run the executable without Studio and check a recorded
input sequence at a fixed tick. If the game also uses `jacgame.studio`, test
the same sequence through [Studio inspection](../../toolchain/code.md#studio-wire-contract).
Keep the [JacGame distribution](../../toolchain/packages.md) intact when it moves.

## For a JacGame Studio project

Open the project with `neojac desktop .`. Enable **Settings → Workspaces →
JacGame Studio**. Select **Studio**, choose the app and select **Run**.
For a WebGPU player, use `neojac code` and open its local URL in a
WebGPU browser if the desktop webview cannot open an adapter.

For browser games, target WebGPU. Use the **greywake** time trial to check
adapter diagnostics, input, captures and replay in Studio. Test key release after moving focus,
simultaneous touch inputs and gamepad disconnects. Verify on HTTPS or
localhost. Report unsupported devices and software adapters separately. Use
the [same portable Jac shader](../../toolchain/code.md#sharing-jac-shaders-between-vulkan-and-webgpu)
for WGSL and SPIR-V when targeting both. Compare buffer results and captures
at a fixed tick with the same starting data and viewport. In Perihelion,
**observatory** runs the [WebGPU player](../../toolchain/code.md#playing-a-frame-plan-with-webgpu)
and **perihelion** runs the same frame plan on Vulkan. Check the bindings
in Assets, then verify pause, step, camera changes and capture in the transport.
If the adapter lacks timestamp queries, keep frame timing visible.

For a WebGPU camera sequence, follow the Beacon Sound tour in `examples/greywake/README.md`.
Reuse the native scene builder with a `WebGraph`. For a fixed scene,
follow the `WebScene` service in `film.jac` and check that two clients
receive the same file. Use `SequenceClock.position` to sample between ticks.
Set `WebGraph.linear_channels` and `linear_slots` for continuous inputs.
Keep visibility and page addresses discrete. For a deferred camera,
pack the native `Temporal.pattern` and advance `jacgame.webgpu.ViewHistory`
once per submitted frame. Check a high-refresh display for repeated
poses and compare stills at exact ticks. Update the texture
clipmap and skeletal pose before recording each keyframe. Check the
compressed file size and decoded size separately. Set `max_plan_bytes`
before opening the plan when targeting a smaller device. Seek away from
a saved frame and render it again with history reset. Check that the
images match and that comparison preserves the current playhead.
Compare native and browser stills at the same resolution, with matching
camera history and subpixel sample positions. In Build,
record requested buffer and texture bytes, frame interval p95, completion
p95 and GPU p95 separately. Restart the tour for a fresh timing window.
The Greywake example in `examples/greywake/README.md`
gives the 720p reference shots and budgets. For a native 1080p timing
run, build `beacon` with `--program --release` and pass
`--width 1920 --height 1080` to the executable.

For a native GPU game, start with `examples/perihelion` and
[Connecting a native viewport](../../toolchain/code.md#connecting-a-native-viewport).
On macOS verify the Vulkan loader and MoltenVK are installed before testing.
Keep simulation buffers on the device across compute and draw passes. Inspect the
bindings and per-pass timings in Studio. Advertise only commands the game can
execute. Verify both standalone play and the desktop viewport, including pause,
resize, selection and stopping. Test shader output against known data before
measuring a release build on the target GPU.

For an indexed 3D scene, use the native **beacon** app in
`examples/greywake`.
Build a mesh with linear colors and normals. Decode PNG or JPEG textures
with `jacgame.image.decode` and specify a decoded byte budget. Bind color
textures as sRGB and data textures with `srgb=False`. For a painted model
beside a streamed landscape, give the terrain `SurfaceMap` coverage on
the landscape alone. Check the model when a tile is evicted. Use `PointLight` for local
illumination. Inspect **Point lights** in World for the unshadowed batch.
Use `shadow_size=256` for a light that needs shadows. Inspect the six
**Lamp 1 shadow** passes and check their cost in Build. Verify light reach and color transfer with bloom disabled first.
Schedule deformation kernels in
`deferred` before the shadow and surface passes. Include each deformation’s
maximum displacement so culling covers the animated geometry. For a rigged
mesh, follow the [skeletal animation guide](../../toolchain/code.md#skeletal-animation).
Expose the local pose with `jacgame.studio.joint_state`. Compare the inspector
with the rendered mesh after seeking between keys and returning to the
original frame. Check that parent indices, clip time and weights match.
Inspect the attachment formats in World. Check **Near shadows** against **Sun shadows**
as a caster crosses the inner map boundary. Test small camera moves with
a fixed light to catch shimmer. With `shadow_page` enabled, inspect
**Shadow page 1** and the other eight layers in Build. Move the camera
across a grid line under a fixed sun. Check for seams and measure the
additional passes with the actual animated scene.
For sunlit mist use `fog=Fog(distance=105.0, density=0.0038)` in
`deferred`. Check the air in a shadow, then hide the caster without
moving the camera. Compare distant silhouettes and nearby objects. Read
fog timings under **Build**. For a local light check **Fog point lights**
or **Fog lamp 1** in World. With the sun off, place a blocker between
the lamp and mist, then hide it and compare the same camera. Decrease `Sun.haze` if the
combined extinction washes out distant landmarks.

For dense opaque scenes, try `occlusion=True` in `deferred`. Inspect
`batch_counts` for **Frustum visibility** and **Camera visibility** on
the same frame. Hide a blocker, move the camera past an edge and compare
each capture with culling disabled. Include all depth passes when deciding
if the saved shading work justifies the cost. For **Contact shadows**, check that a
small raised object darkens the floor opposite the sun, that turning
the sun moves the shadow and that hiding the object clears it. Use `Camera.bloom = 0.0` when testing
whether a material change stays within a particular surface. Restore the
lens settings for the final capture. To verify diffuse bounce, place an
emissive panel beside a neutral floor. Hide the panel and check that
the color cast disappears. To check **Screen reflections**, set
`reflection_length` to the desired reach in world units. Use a smooth
metallic plane, then a rougher one. Check that a hidden object leaves
the original sky reflection and that a visible reflected edge softens
with roughness. A source outside the viewport cannot contribute
to this screen-space pass. To test **World bounce**, enable
`reflective_size` and put a colored wall in sunlight just beyond the
camera frame. Check **Reflected sunlight** in Assets, then hide the wall
and verify that the floor loses its tint. Check saved views from more than one camera position and capture the
same poses on each device with the built program's `--capture` option.
Use `jacgame.play.Clock` to advance simulation independently of rendering
and `Tape` to replay inputs. Verify the final state after rewinding through
a checkpoint. Render comparisons offscreen with `present=False`.
For [rigid bodies](../../toolchain/code.md#simulating-rigid-bodies), use
`jacgame.dynamics.World` in the native game or simulation service. Advance
it once per fixed tick, drive rigid mesh transforms from body poses and
check a fast impact against thin geometry with continuous collision.
When rendering between ticks, use `Motion.blend` for the displayed pose.
Record the exact sample position with the camera and check that replaying
a take between ticks reproduces its pixels without moving the playhead.
For temporal rendering, give each camera its own `Temporal()` and advance
it once per submission. Reset the history on both the camera and the GPU
at a cut. Compare fixed sample counts at the same simulation tick. Move
a foreground object away and check the exposed background for trails.
For [cooked meshes](../../toolchain/code.md#cooking-and-loading-meshes),
capture matching frames from generated and packed assets. Compare them on
each target. Inspect mesh sizes and swatches in Assets, and budget for the
largest decoded entry and any caller-held references. Partition opaque
parts before creating detail ranges. Inspect batches per level in Assets
and reserve two batches per index page, including the last partial page
of each mesh. Leave order-sensitive triangles in their authored order.
For [multiple levels of detail](../../toolchain/code.md#selecting-detail-on-the-gpu),
check the geometry and shadow at the exact transition and from both sides.
For adaptive static geometry, partition with a positive `max_error`
before cooking. Inspect **Adaptive geometry** in Assets. Compare patch
edges at different zoom levels and match the cooked and source views.
Verify that the combined buffer cost fits the device budget. For
[hierarchical detail](../../toolchain/code.md#combining-distant-objects),
check both zoom and distance. Verify that parent geometry never overlaps
active child draws in the main view or the shadows.
For a [streamed landscape](../../toolchain/code.md#streaming-a-landscape),
inspect the queue and both page counts in Build while crossing cells.
Check the proxy before a load, after eviction and when the pool fills.
Wait for residency before offline captures and compare them to the fully
loaded scene. Include staging memory in the device measurement.
For a [moving mesh](../../toolchain/code.md#moving-a-mesh-along-a-route),
verify the route against the actual terrain, include hull clearance, and
check cinematic camera clearance throughout the shot.
For a [network race](../../toolchain/code.md#hosting-a-native-race), run
a headless server and two clients on loopback. Compare authoritative
checkpoint ticks with both clients. Check the lobby, disconnect during a
run and use **Leave race** to replay confirmed input. Hide absent actors
in both the camera and shadow passes and check the cockpit at close range.
For a [skinned model](../../toolchain/code.md#skeletal-animation), load the
selected glTF skin with `jacgame.assets.import_actor`. Inspect the parent
order, then check a pose between keys against the source animation.
Compare positions, normals and the previous pose on Vulkan and WebGPU.
For painted meshes, supply sidecar images by URI or embed them in the
GLB. Compare the **Base color maps** previews with the layer numbers
on the materials in **Assets**. Inspect UV seams, check a plain triangle alongside
two different layers and verify the cooked appearance on both targets.
Pass the pose data to `deferred` with `attributes=` to keep UVs intact.
For [sequences](../../toolchain/code.md#scrubbing-a-native-sequence), use
`jacgame.animation.Track` with an independent clock. Check that a frame
exported offline matches its Studio take at the same tick.
For [spatial audio](../../toolchain/code.md#playing-spatial-audio), update
the listener from the active camera. Reset the mixer on seek and keep
offscreen comparisons silent. Test placement with offline stereo samples.

For live scene inspection in a browser space, follow
[Connecting a game](../../toolchain/code.md#connecting-a-game) and the Greywake
example in `examples/greywake`. Import `GameView` from `jacgame.gameview`.
Derive object ids, positions, events and tracks from the simulation.
Keep the simulation on a fixed tick, record input per tick and replay from a
known starting state. Keep renderer measurements separate from simulation time.
Use the viewer's discovered Studio controls when Follow is on. The person is
watching the world: make one `studio.edit` per idea, with a short `label` and a `why`
they can read as it happens, and use `studio.look` before you talk about an object. Verify an actual
run, rewind to a known tick and compare a saved take after making a change.

For multiplayer, keep the clock on the server. Advertise the operations that
are currently available and reject time changes while connected. Keep room
credentials out of snapshots. Include the participants' input histories in a
capture and verify that replay still works after closing the room. See the
Greywake race service and the `network`, `crew`, `physics` and `streaming`
fields in its inspection snapshot.
