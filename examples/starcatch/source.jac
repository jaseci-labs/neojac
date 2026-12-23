"""Pack the Canvas geometry and pixel font once for the browser."""
import from jacgame.render { WebGraph }
import from jacgame.play { Clock }
import from jacgame.serving { WebScene }

glob board: WebScene = WebScene(cook);
def cook -> bytes;
def:pub scene -> File;
