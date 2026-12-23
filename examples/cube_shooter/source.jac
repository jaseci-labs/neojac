"""Cook the shared Cube Shooter frame plan and HUD glyphs for WebGPU."""
import from cubeview.view { Stage }
import from jacgame.render { WebGraph }
import from jacgame.canvas { RectBatch }
import from jacgame.play { Clock }
import from jacgame.serving { WebScene }

glob board: WebScene = WebScene(cook);
def cook -> bytes;
def:pub scene -> File;
