"""Open the harbor race in a page: the desktop's game, compiled to WebAssembly."""
import from jacgame.player { asked, play }
import "./page.css";

with entry {
    await play(
        window,
        "bay",
        document.getElementById("root"),
        asked(window, ["pilot", "mute", "join", "room"]),
        stick=True,
    );
}
