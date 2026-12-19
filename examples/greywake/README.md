# Greywake

Pilot the launch through the three glowing buoys in order and finish at the
lighthouse dock. The timer starts when you sail. A bell marks each crossing.

Open this directory with `neojac desktop .`. Turn on **Settings → Workspaces →
Game Studio**, choose **Studio**, then **Run**. For a standalone browser game
run `neojac dev greywake`. WebGL 2 is required.

- Drag to orbit. Scroll to zoom, click to select and press **F** to frame.
- **W/S** control the throttle and **A/D** steer. The arrow keys work too.
  **Space** starts or pauses the run. **R** rewinds.
- In Studio, choose **Fly** to move the camera with WASD. Choose **Dolly**
  to see the camera track or **Map** to inspect the course from above.
- In **Playtest**, choose **Harbor approach** for the automatic pilot.
  Rewind and replay to check the run. One tick is 1/60 second. Recording
  stops after ten minutes. A packed input is steering plus three times the
  throttle, each control taking the value −1, 0 or 1.
- Capture a take, select it and choose **Compare with current** to reproduce
  the view against the running game. The comparison restores the live run.

The game is written in Jac. The browser renderer uses the two Three.js ES
modules under `three/`, distributed with their license. The water and sky
shaders, geometry and synthesized bell belong to this example.
