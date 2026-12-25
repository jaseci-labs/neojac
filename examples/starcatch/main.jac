"""Move the paddle with the mouse and keep a streak of falling stars alive."""
import sys;
import time;
import from jacgame.play { Clock }
import from jacgame.render { FrameGraph }

def draw(gpu: FrameGraph, art: Art, star: Drop);
def benchmark(gpu: FrameGraph, art: Art, hardware: bool);

with entry:__main__ {
    timed = "--benchmark" in sys.argv;
    gpu = FrameGraph(640, 360, "" if timed else "Star Catch");
    try {
        art = Art();
        art.layer.install(gpu);
        if timed {
            benchmark(gpu, art, "--hardware" in sys.argv);
        } else {
            clock = Clock();
            last = time.monotonic_ns();
            star = Drop();
            while gpu.poll() and not gpu.key("Escape") {
                now = time.monotonic_ns();
                (mouse, _) = gpu.cursor();
                if star.advance(mouse, clock.advance(now - last)) {
                    gpu.title(f"Star Catch   /   Streak {star.score}");
                }
                last = now;
                draw(gpu, art, star);
            }
        }
    } finally {
        gpu.close();
    }
}
