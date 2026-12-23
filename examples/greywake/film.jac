"""Serve the WebGPU tour of the native flight's coast and edit its scene."""

import from jacgame.scene { Scene }
import from jacgame.serving { WebScene }
import from jacgame.objects { Cue }
import from jacgame.backstage { Backstage }

glob tour: WebScene = WebScene(record_tour),
     yard: Yard = beacon_yard(),
     stage: Backstage = set_stage();
def:pub crossing -> File;
def:pub direct_scene(op: str, value: str) -> Cue | None;
def anchored(scene: Scene) -> str;
def set_stage -> Backstage;
