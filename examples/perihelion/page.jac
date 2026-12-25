"""Open Perihelion in a page: the desktop's program, compiled to WebAssembly."""
import from jacgame.player { play }
import "./night.css";

with entry {
    await play(window, "web", document.getElementById("root"));
}
