# Greywake

This example uses **JacGame 0.6 Preview**. It holds two games, and each is one
program that runs on the desktop with Vulkan and in a page with WebGPU.

| Game | On the desktop | In a page |
| --- | --- | --- |
| The harbor race | **launch** | **greywake** |
| [Beacon Sound](#beacon-sound), a flight along the coast | **beacon** | **passage** |

The native games require Vulkan. On macOS, install the Vulkan loader and
MoltenVK. The pages need a browser with WebGPU, on localhost or HTTPS.
To try a release build outside Studio, run the build commands below from this
directory, then move the resulting executable to an empty directory.
If you use `--assets`, distribute the cooked archive with the native game.

## Harbor time trial

Pilot the launch through the three glowing buoys in order and finish at the
lighthouse dock. The timer starts when you sail. A bell marks each crossing.

```sh
neojac build launch --program --release -o launch
./launch --pilot
```

For the page, run `neojac dev greywake` and open the address it prints. A page
takes its options in the address: `/?pilot&mute` is `--pilot --mute`.

- **W/S** control the throttle and **A/D** steer. The arrow keys work too.
  **Space** starts or pauses the run and **R** rewinds. **P** starts the
  pilot, **T** plays the recording and **M** shows the map.
- Drag to orbit, use **−** and **=** to zoom, click to select and press
  **F** to frame. **Esc** closes the window.
- With the game focused, press a button on a standard gamepad. Use the left
  stick or directional pad to sail. The right and left triggers also give
  forward and reverse thrust. **Start** pauses or resumes and the left
  center button rewinds.
- Use `--mute` to disable sound or `--width 1920 --height 1080` for a 1080p
  viewport.

Open this directory with `neojac desktop .` to use Studio. Turn on **Settings →
Workspaces → JacGame Studio**, choose **Studio**, then **Run**.

- Choose **Fly** to move the camera with WASD. Choose **Dolly**
  to see the camera track or **Map** to inspect the course from above.
- Open **Assets** in **Details** and select **Contours** under **GPU passes**.
  Switch from **Lit** to **Wireframe** to see the active index count change.
  Inspect the vertex and fragment bindings and open **Source** for the terrain
  shader. To frame or isolate an object, select it under **Scene** instead of
  selecting its draw pass.
- In the transport, choose **Harbor approach** for the automatic pilot.
  Rewind and replay to check the run. One tick is 1/60 second. Recording
  stops after ten minutes. A packed input is steering plus three times the
  throttle, each control taking the value −1, 0 or 1.
- Capture a take, select it and choose **Compare with current** to reproduce
  the view against the running game. The comparison restores the live run.

The sky, water, terrain and model shaders live in `seascape.jac` and its
implementation files. The launch, buoy rings, lighthouse beam and gull use the
scene in `model.jac`. Run `neojac test seascape.jac` on a Vulkan host to check
the rendering.

## World and collision inspection

Choose **Physics** to see the solver's live collider geometry. From a fresh run
hold W to push the floating crate off course. The hull and cargo use buoyancy
at four points. Each point samples the waves at its own position and
damps the vertical speed from both translation and rotation. The propeller
loses thrust as the hull leaves the water. Run `neojac test water.jac` to
check the force calculations independently of the renderer.
The game saves the solver's state every 300 ticks. Rewinding restores
that checkpoint and simulates the remaining inputs.

In **Fly**, use WASD to explore the islands. **Streaming** shows the three
mesh resolutions. Each cell covers 32 metres. The camera holds a 9 × 9
window of meshes. The simulation holds separate height fields around the
boat and the crate, sampled from the same terrain. Moving the camera
therefore cannot unload the ground under a moving body.

`trial.jac` steps the boat and the crate with `jacgame.dynamics`, so the
desktop and the page run the same solver. Run `neojac test trial.jac` to check
the pilot's times at the marks, replay a saved pose and test collisions.

## Race with other boats

One boat's player hosts the races, or a machine without a display does. The
server needs no graphics device and holds up to 32 rooms.

```sh
./launch --host 127.0.0.1 49070
```

A boat joins from the desktop or a page. Without a room it gets a new one, whose
code shows at the bottom of the screen. The others give that code:

```sh
./launch --join ws://127.0.0.1:49070
./launch --join ws://127.0.0.1:49070 --room 67455A
```

In a page, open `/?join=ws://127.0.0.1:49070&room=67455A`.

Up to four boats share a race. The first one in presses **Enter** to start a
three-second countdown. **L** leaves the race. Each boat runs its own physics,
so you can pass through another player's translucent boat.

The server orders inputs at 60 Hz and gives every boat the same ones, so every
screen shows the same race. It returns a neutral control after half a second of
silence, and a boat that is silent for ten seconds loses its place. A race
lasts up to ten minutes. After leaving, you can rewind and replay your run.
Use trusted players only. A `ws://` connection has no encryption.

## Inspect animation and cost

Choose **Sequence → Wingbeat**, then **Frame** and **Isolate**. Scrub between
ticks 9 and 27 to compare the upstroke and downstroke. The inspector reports
the four joints of the skinned mesh under **Local pose**. Compare the
left wing with its tip and watch the signed rotation about Z change. **Assets** shows
vertex and index storage, material types and surface properties for the selected
model.

**Build** shows the adapter and measures frame intervals. If the
adapter offers timestamps, it also shows GPU render time. Each measurement
retains up to 240 samples. Starting a run clears the timing history.
The frame budget uses the 60 Hz simulation target.

## Beacon Sound

Choose **Studio → beacon → Run** or run `neojac dev beacon` in this directory.
You need a Vulkan 1.1 display with floating-point color attachment support.
For the page, run `neojac dev passage`. It plays the same flight with the same
controls, and takes its options in the address, as in `/?pilot&mute`.

Drag to look around or use the arrow keys. Fly with **WASD**, use **Q/E**
to descend or climb and hold **Shift** for speed. **Space** pauses the
sun and waves. **R** returns to the approach. **Esc** closes the window.

With the flight window focused, use a standard gamepad's left stick to
move, right stick to look and bumpers to descend or climb. Press the
left stick for speed. The bottom face button starts a cockpit run.
Use **Start** to pause or resume and the left center button to return
to the approach. In the cockpit, the left stick or directional pad and
the bumpers control thrust. Replay uses the same recording as keyboard flight.

Choose **Channel** for the waterline or **Beacon** for the lantern. Save a
view, move and recall it to restore your position, direction and lens.
Moving off a preset or framing a grove or gate switches the selector
to **Free**. Choose the preset again to return to it. Select **Free**
while following a moving subject to detach the camera in place.
In the transport, pause and step to advance the waves by 1/60 second.
Press **Enter** for a timed run from the cockpit. Use **W/S** for forward
or reverse thrust, **A/D** for lateral thrust and **Q/E** for altitude.
Cross Jetty, Lantern, Narrows and North pass in order, heading north.
Aim for the moving cyan lights. Amber gates lie ahead and green ones
are complete. Inspect **Next hoop** in World to see the compute
dispatch and the exact rows it changes.
The harbor bell climbs in pitch at each crossing. Its position follows
the hoop as you fly away. Rewinding clears the sound. Use `--mute` on the
built program to play without opening an audio device.
Use **R** to leave the cockpit for inspection.

`scenes/beacon.scene` holds the four gates and the channel marker, in the order the race
flies them. In Studio, drag **Jetty** to move the gate, or select it and change **at** in **Details**.
The recorded flight replays through the new course at once. A gate's **size** scales the
hoop and the opening to clear, and its **pitch** sets the note of the bell. Copy a gate to
add one. The race takes 1 to 8 gates and one marker, and Studio names the rule when an
edit breaks one. Capture a take before an edit and choose **Compare with current** to see
both courses at the same tick. **Save** writes the file. The program carries that
file, so `neojac dev` builds it again and leaves the flight running.

The lighthouse and the lamps stay in the code, because their light
values are part of the shaders.

To fly against a second pilot, build the program and start a dedicated
server. Use three terminals on the same computer for this example.

```sh
neojac build beacon --program --release -o build/beacon
build/beacon --host 127.0.0.1 49060
```

Run `build/beacon --join ws://127.0.0.1:49060` in each of the other two
terminals, or enter `--join ws://127.0.0.1:49060` in the Studio app arguments
for one player. A page joins with `/?join=ws://127.0.0.1:49060`. Add `--pilot` to fly either lane automatically. The server
hosts one race, needs no graphics device and exits when the race ends.
Use trusted peers only. These connections have no authentication or encryption.

A three-second countdown starts when both players are ready. The **Play** details
show the server and local ticks, the last input round trip and rival
progress. The server scores each flight at 60 Hz. Equal finish ticks tie.
The second pilot has 30 seconds to finish after the first, subject to the
ten-minute limit. Leaving early ends the race for both players.

Choose **Leave race** or press **L** to return to solo play. The game
discards unconfirmed controls. You can now replay your own confirmed
flight, including after a disconnect. The rival belongs to the live race
and stays out of the recording.

In the transport, choose **Fly the channel** to run the pilot. Click a split
in the **Play** details to rewind, then replay or resume flying. The flight records
up to ten minutes of input. Live input after rewinding replaces the future.
**Step** follows recorded input while it is available. At the finish or
the recording limit, rewind before stepping again.

**Capture** keeps the camera, inputs and frame. Click the thumbnail and
choose **Compare with current**. Drag the wipe to compare the saved PNG
against a fresh render of the same tick. This leaves the live flight alone.
**Replay inputs** starts the recorded run. Export a take before closing Studio.

Live flight combines successive subpixel samples. **Capture** and exported
images start fresh and combine four samples at a fixed time. This keeps
comparisons repeatable after a camera cut or a replay. In **Assets**, see
**Previous positions** for the vertex data retained before animation.
**Geometry** measures motion from both camera and object movement.
**Resolve** uses those vectors to find last frame’s light and
rejects history where new surfaces appear.

In **Assets**, inspect **Swell** to see the Jac compute pass that updates
201,601 water vertices. **Camera visibility** and **Sun visibility** test
bounds for clusters of up to 64 triangles, including the full travel of each
wave. **Page 1 visibility** through **Page 9 visibility** test the region
near the camera. **Sun shadows**, the nine **Shadow page** draws and
**Geometry** share the same positions and indices. The pages give the
cockpit and nearby trees eight times the shadow detail per metre. Inspect
**Most instances** of **Geometry** for the number tested. The visible count stays on the GPU. **Lighting** reads four surface textures and writes linear HDR.
For a depth culling comparison, set `GREYWAKE_OCCLUSION=1` before
starting **beacon** or Studio. Restart the running game after changing the
setting. In **Assets**, compare
**Frustum visibility** with **Camera visibility**. The **Occluder depth**
pass and seven depth reductions let the GPU skip fully hidden clusters.
With the setting enabled, `build/beacon --capture coast-` prints the
clusters drawn before and after the depth test for each view. Compare **Channel** with
**Approach**. The open harbor defaults to off because the extra passes
can cost more than the saved shading.

In **Assets**, select **Atmosphere** to inspect the 192 × 108 sky table.
Switch to **Channel** to see the low sun reflected across the waves.
Select **Fog scattering** to inspect the 64 slices of mist above the
water. The lighthouse and cliffs interrupt the sunlight. In **Beacon**
it also holds the glow around the lantern and the light at the keeper’s
door, which uses the lamp’s six shadow maps. Follow the
three **Fog integration** passes to **Volumetric fog**. Compare the
waterline with the view from the lantern. The mist thins with altitude,
and the effect stops at the visible surface or 105 m, whichever is closer.
Select **Screen reflections** and inspect the water below the shoreline in
**Channel**. Rays trace up to 90 m.
Reflections of objects fade at the screen edges. **Resolve** softens
reflected details on the water while preserving the sharp shore.
The scene uses `aerosol_depth=0.018` to keep distant gates readable.
Select **Lamps** for the lantern gallery and the keeper’s door.
**Lamp shadow 1 visibility** finds nearby shadow casters.
The six **Lamp shadow 1** passes record the view from the porch light
in each direction at 256 × 256 pixels. The light can reuse visibility
while the scene streams no new bounds. The water and boat animate in
the shared position buffer, so the depth maps refresh each frame.
**Contact shadows** checks for nearby surfaces along a 0.6 m ray toward
the sun. Look at the base of the lighthouse and the trees in **Beacon**.
**Probe rays** sends rays from a grid of probes around the camera into the
coast, whether or not it is in view. Follow **Probe hits**, **Probe
shadows** and **Probe light** to **Light around**, which hands each
surface what reaches it from the sky, the rocks and the lighthouse.
Inspect **Bloom 2x** through **Bloom 16x** for the filtered light around
the lantern and the bright reflections in the channel. **Tone mapping**
combines the four scales and prepares the image for the display. **Build**
shows how many pipelines the renderer prepared for the frame graph.
The wide map and all nine pages share a pipeline. The chart shows each pass
separately when GPU timestamps are available. **Assets**
shows just the most expensive pass in the latest sample.

In **Assets**, select **Headland** to inspect **Adaptive geometry**. The coastline shares its vertices across
detail levels. Each patch keeps its border and switches triangles as
you fly. **Stored triangles** includes every alternative. **Full detail**
and **Coarsest** describe the two extremes before culling.

Click **Frame** for a close view of
the 8192 × 8192 stone and soil texture. Its 101 physical pages hold the terrain around the camera
at eight scales. The finest tiles cover two meters each. Move along the
shore to see the resident, pending, loaded and evicted counts change.
During flight, up to four new tiles arrive each frame. Captures finish
loading the requested view before reading its pixels.

Select **Buoy** in the outliner and click **Frame** to inspect the
red channel buoy. Its cylindrical float displaces water under a plane
sampled from the ocean shader’s twelve waves. A spring limits its distance
from the anchor. Choose **Sequence** in the transport, pause at tick 45 and inspect the
position, velocity and spin under **Rigid body**.

Select **Windward** in the outliner and click **Frame**, or choose the
**Cutter** camera. The boat follows a closed course on a navigation mesh
built from the seabed. Its hull samples the same twelve waves as the water.
Beyond the harbor, the ocean mesh filters out wavelengths shorter than twice
the local vertex spacing. The seabed shapes foam and color along the shore.
The Figures pass bends the hull, main and jib in one GPU dispatch.
Under **Local pose**, check each sail’s parent, pivot and signed rotation
about Y. Select **Windward** in **Assets** and compare ticks 108 and
258. The main and jib turn independently while both pivots stay fixed.
The trim clip lasts eight seconds. Vertex weights
keep them attached at the mast. The hull follows the water. Pose sampling
uses the selected tick, so jumping to another tick works without replaying
each wave. **Home** returns to the approach view.

Choose **Sequence** in the transport, then **Play sequence** for a 12-second dolly from
the waterline to the lantern and out over the channel. Drag the playhead,
step a frame or select a track to inspect its subject. This freezes the
flight recording. During native playback the camera, moving scenery and
buoy follow the time between ticks. A saved take preserves that exact
position for comparison. Scrubbing still lands on whole ticks.
Choose **Playtest** and resume to return to the previous camera.

By default Beacon renders at 1280 × 720.
Use `build/beacon --width 1920 --height 1080` to play at 1920 × 1080. The same
setting controls PNG dimensions for `--sequence` and `--capture`.

The built app can render the dolly without opening a window or an audio
device. Give `--sequence` the filename prefix, first tick, last tick
(inclusive) and stride. This example writes one PNG per second.

```sh
neojac build beacon --program --release -o build/beacon
build/beacon --sequence harbor- 0 720 60
```

To capture the three initial views without flying, run the built program
with a filename prefix. The following commands write `coast-Approach.png`,
`coast-Beacon.png` and `coast-Channel.png` in the current directory.

```sh
neojac build beacon --program --release -o build/beacon
build/beacon --capture coast-
```

### Cook the coast

Build the native program as above, then run it with the following arguments
to store the ocean, headland, lighthouse, sailboat and pine groves as
compressed meshes. Each part groups nearby triangles into clusters
of up to 64 vertices and 64 triangles for camera and shadow culling.
Cooking runs without a window, GPU or audio device.

```sh
build/beacon --cook build/coast.zip
build/beacon --assets build/coast.zip --capture packed-
```

The packed views should match the three source views on the same device.
Use `--assets` with the absolute path of the pack in the **beacon** arguments
field to inspect it in Studio. With this option, missing or invalid entries
stop loading. Without a pack, the game builds procedural meshes and imports
the embedded lighthouse at startup. Rebuild the game and cook a new pack
after editing geometry, skin weights or textures. Rebuild older packs
for the NJMS 7 layout.

The lighthouse lives in `models/lighthouse.glb`. Edit it in a glTF authoring
tool and export a self-contained glTF 2.0 binary. The static mesh importer
uses the default scene, applies node transforms, and converts forward from
−Z to +Z. The masonry uses an embedded 512 × 512 PNG shared across
the limewash, red paint, stone and limestone. Follow the **Lantern rise**
track to see the mortar lines up close. In **beacon**, switch
between **Beacon** and **Approach** to check the same texture at a distance.
Use opaque metallic-roughness factors with optional base color maps
of the same size. Keep luminous surfaces untextured with emission
proportional to the base color.
`jacgame.assets.import_gltf` also accepts a JSON document as bytes with a
dictionary of buffer and image URI strings mapped to their bytes.

In **Assets**, select **Lighthouse** to inspect its source, vertex count,
buffer size and material colors. Scroll to **Base color maps** to see
the limewash texture. Match **Layer 0** to its materials below.
**Frame** takes you to the lantern.
Select **Sailboat** and click **Frame** to follow the cutter.

Search for **Pines** in **Assets**. Each grove combines trees in one
12-metre cell. Frame a grove and fly away from it to see the change in
detail. At 48 metres from its center, the camera and shadow passes both
switch to the simpler trees. Assets shows the triangle count and number of
clusters at each level. Expand a color to see which other groves use it.

Search for **Canopy** to see groups of neighboring groves. At a distance,
one mesh of treetops replaces several groves. The selector uses lens angle,
frame height and a 14-pixel error budget. **Detail mesh** shows **Combined**
or **Individual groves**. Choose **Frame** to examine the smaller groups
and **Home** to return. **In canopy** means a larger mesh currently draws
that grove. Rebuild any older pack to include the canopy meshes.

The generated scene keeps both levels in memory. With `--assets`, the
simpler trees stay loaded and the game requests detail within 51 metres.
The extra three metres give the worker time to read each mesh before the
switch. A camera jump may briefly show the simpler trees. Capture and
offline rendering wait for detail. Rebuild older packs with `--cook` to
include the cluster boundaries and the compressed index sequences.

In Assets, **Detail mesh** reports **Proxy only**, **Loading** or
**Resident**. **All levels** counts the full uncompressed mesh data.
The game sizes the pool for overlapping requests using the packed
vertex and cluster counts. Open **Build** to check the 1.84 MiB
geometry pool, pending data and
loaded and freed grove counts. The static coast, distant trees, visibility
buffers and transfer memory are separate. For a quick check, frame
**Pines-7-7**, return Home and watch the resident count change.
