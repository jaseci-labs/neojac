"""Open Star Catch in a page: the desktop's program, compiled to WebAssembly."""
import from jacgame.player { play }
import "./star.css";

with entry {
    await play(window, "web", document.getElementById("root"));
}
