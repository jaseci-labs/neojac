"""Cube Shooter simulation and flock steering with the shared JacGame view."""
import sys;

import from cubeview.view {
    View,
    cube_open,
    cube_close,
    cube_key,
    cube_yaw,
    cube_pitch,
    cube_flock,
    cube_step,
    cube_box,
    cube_trail,
    cube_present,
}

glob KEY_W: int = 87,
     KEY_A: int = 65,
     KEY_S: int = 83,
     KEY_D: int = 68,
     KEY_SPACE: int = 32,
     KEY_RIGHT: int = 262,
     KEY_LEFT: int = 263,
     KEY_DOWN: int = 264,
     KEY_UP: int = 265;

def play(view: View);

with entry:__main__ {
    view = cube_open();
    try {
        play(view);
    } finally {
        cube_close(view);
    }
}
