"""Cook the orbit simulation for browsers from the shared disk."""
import from jacgame.render { WebGraph }

import from jacgame.serving { WebScene }

glob stars: WebScene = WebScene(cook);
def cook -> bytes;
def:pub starlight -> File;
