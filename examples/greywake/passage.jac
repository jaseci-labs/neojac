"""Open Beacon Sound in a page: the desktop's flight, compiled to WebAssembly."""
import from jacgame.player { asked, play }
import "./page.css";

with entry {
    await play(
        window,
        "sound",
        document.getElementById("root"),
        asked(window, ["join", "pilot", "mute"]),
        stick=True,
    );
}
