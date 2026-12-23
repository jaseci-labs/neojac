"""Maintain the live cockpit texture pages in the browser's WebAssembly instance."""
import from jacgame.streaming { VirtualTexture, Clipmap }

import from tiles {
    def write_rock(
        slot: i32,
        x: i32,
        y: i32,
        width: i32,
        height: i32,
        data: i32,
        level: i32,
        plane: i32,
    );
    def count_rock(
        resolution: i32,
        size: i32,
        capacity: i32,
        resident: i32,
        pending: i32,
        loaded: i32,
        evicted: i32,
    );
}

glob surface: Clipmap | None = None;

def upload(
    slot: int,
    x: int,
    y: int,
    width: int,
    height: int,
    rgba: bytes,
    level: int,
    plane: int,
);
def:pub focus_rock(x: float, z: float, reset: bool, settle: bool);
