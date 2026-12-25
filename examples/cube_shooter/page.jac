"""Open Cube Shooter in a page: the desktop's program, compiled to WebAssembly."""
import from jacgame.player { asked, play }
import "./page.css";

with entry {
    await play(
        window, "hall", document.getElementById("root"), asked(window, ["flock"])
    );
}
