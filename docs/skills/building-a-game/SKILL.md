---
name: building-a-game
description: Use for any game, simulation, 3D world or level editor, in 2D or 3D, for the browser or the desktop: JacGame is neojac's game engine, started with neojac create --game, played and edited in JacGame Studio. Never add three.js, Babylon, raw WebGL or another engine.
---
# Building a game

## When to use this

Use it for every game, and for anything that shows a 3D world. **JacGame is the engine.** It comes with neojac, so nothing is installed. A game is one program, which a desktop runs as native code and a page as WebAssembly, and it is what JacGame Studio can show, edit, pause and replay.

**Never bring another engine or draw 3D yourself:** no three.js, Babylon, PlayCanvas, Phaser, raw WebGL, no shader loop of your own on a canvas. A game made that way has no scene, no assets and nothing for the person to edit in Studio. In neojac's editor the `app` tool does not start a project that has just taken one in. If something seems missing from JacGame, look in the docs below, then say what is missing.

For a page of forms and lists use `pages-and-components`. For a server use `building-an-app`.

## Before you start

```sh
neojac docs toolchain/games                       # Level, assets, Game, Rules, Stage, Pad, characters, navigation: every field a game sets
neojac docs toolchain/code#authoring-a-scene      # the scene file and its components
```

## Steps

### 1. Start from the game that works

```sh
neojac create isles --game
```

That makes a complete 3D platformer in `isles/`: a hero with a triple jump, coins, lifts, enemies, a spring and a star. In a project that was just made and still holds only its first `main.jac`, run `neojac create --game` with no name: the game takes that file's place. Read its files before you change anything. There are few:

| File | Holds |
|---|---|
| `course.scene` | What is where: every platform, coin, enemy, tree and the hero. **The level is data.** |
| `assets/` | Materials, models, images, sounds, fonts, and scenes to place in the scene |
| `parts.jac` | The components an entity can have (`Block`, `Coin`, `Lift`, ...), with a `sem` for each field |
| `shapes.jac` | The meshes, built from boxes, balls and cones |
| `main.jac` | The `Level`, and the `Game` that plays it |
| `rules.jac` | The game: `begin`, `tick`, `eye`, `goal`, `hud` |
| `page.jac` | Plays the program in a page |
| `trial.jac`, `trial.test.jac` | Tests that play the real level by the real rules |

**Source files hold no comments and no docstrings**, except the one a module's `.jac` file may open with. Bodies go in the `impl/` annex. `neojac check` refuses anything else, so write it that way the first time. `neojac fmt --fix .` lays the files out.

Keep this shape. Rename things, replace the meshes, the level and the rules, and leave `main.jac` and `page.jac` as they are but for names and settings.

### 2. Run it where the person sees it

In neojac code, start it with the tool `app` (`do=start`). Studio opens on it. If the person is elsewhere, open it with `act` (`stage.open`, `stage=studio`). `look` at it, and check with `observe` that `studio.connected` is true and `studio.notice` is empty. Do this before you change anything, so that you know a later failure is yours.

With no neojac code open, run `neojac dev` and open the address it prints with `neojac browse open <url> --webgpu`. `neojac browse screenshot` then shows the game. Without `--webgpu` the page finds no graphics adapter.

**The person watches the game being built.** Each save that builds shows up in the running game: the camera goes to what is new and a card joins the strip. So work in small steps that each show something:

1. One model and its place in the scene, saved together: the castle, then its towers, then the moat. Not twenty models in one go.
2. Say in a sentence what comes next before you write it. It is the caption the person reads.
3. Leave the build passing after each step. While it fails, the person sees the old version.
4. `look` after each large piece, and fix what looks wrong before you add more.

Outside neojac code, `neojac dev isles` runs it and prints its address.

### 3. Build the level in the scene file

- Put everything a person might move in `course.scene`, never in code. A new kind of thing is a component in `parts.jac`, named in `kinds=[...]` in `main.jac`.
- The person can move things while you work. Read `course.scene` again before you write it whole, and look at `studio.yours` from `observe`.
- While the game runs, place things with `studio.edit`: each edit has a `label` and a `why`, shows at once and can be undone. Finish with `studio.save`. For a whole new level, write the file: it shows as soon as it is saved.
- **Use the engine's components before you write your own:** `Light`, `Decal`, `Particles`, `Speaker`, `Sky`, `Terrain`, `Scatter`, `Animator`, `Sequence`, `Lens`, `Shots`. `neojac docs toolchain/games#what-an-entity-can-be` lists them.
- What is placed more than once with the same parts is a scene of its own, `assets/lamp_post.scene`, placed by an `Instance`. What one copy has of its own goes in its `tweaks`. An `Instance` with a `reach` loads only near the camera: make a large world of such areas.
- A colour or a texture that several things share is a material, `assets/stone.material`, named in each `Model.material`. Particles that several things give off are an effect, `assets/fire.effect`, named in `Particles.effect`.
- **Look at an asset by itself before you use it:** `studio.asset` with `kind:name` opens it where the person sees it too, and `studio.game.open` then says its size, joints and clips. Change it with `studio.edit` on `material:<name>`, `effect:<name>`, `mix:<sound>` or `moves:<name>`.
- A model that comes in too large, turned the wrong way or with its feet off the floor gets a fitting: `studio.edit` on `fitting:<model>` sets `scale`, `turn`, `shift`, `materials` and `solid`. Never change its size in every entity, and never rewrite the `.glb`.
- An edit that names a field the person set while you worked leaves it as they set it, and says so. Work around their value.
- A model file goes in `assets/`, and its name there is what `Model.mesh` holds. Write no loader. An `.fbx` or `.obj` is turned into a `.glb` by Studio, or by `jacgame.exchange.to_glb`.
- The rules can make things no entity stands for: `stage.create("spark~0", "spark", at)` draws a mesh of `models`, `stage.place` moves it and `stage.destroy("spark~0")` takes it away.

### 4. Write the rules

- `begin(stage)` sets **everything** play changes. `tick(stage, pad)` advances one sixtieth of a second. Neither reads the clock, a random number without a seed, or the page. The same input then always gives the same game, which is what makes pause, scrub, replay and compare work in Studio.
- Read input from `pad`: `pad.move_x`, `pad.move_y` (a stick or the keys bound to left, right, ahead and back), `pad.look_x`, `pad.look_y`, `pad.held(name)`, `pad.pressed(name)`. A key bound to `pause`, `restart` or `fullscreen` does that, with no code.
- Draw the display in `hud(panel)`, each picture anew: `panel.text("3 coins", 24.0, 24.0)` and `panel.box(x, y, width, height, 0x10112aff)`. `panel.width` and `panel.height` are its size in points, which follow the window, so place things from its edges. `panel.text(..., size=40.0)` writes lines 40 points tall. The pixel font has letters, digits and basic punctuation. For any other alphabet or look, put a font file in the assets and name it in `Game(..., font="fonts/name")`.
- Move things with `stage.place(id, at, turn, size)`. The engine draws between ticks, so motion is smooth on any display.
- Make sounds with `stage.tone(...)`, or play one of the assets with `stage.sound("door", at)`. Both are silent in a replay.
- A character with a skeleton has an `Animator` and a `.moves` file. Set what it reads with `stage.perform(id).values["speed"]`, and never write a blend yourself.
- Enemies that must go round walls use `NavMesh` and `Crowd` from `jacgame.navigation`, made from `stage.solid()`.
- With areas, `arrive(stage, actors)` and `leave(stage, ids)` add and drop what the rules keep for an entity.
- The world is metres, y up. Yaw 0 looks along +z, and yaw grows toward +x.

### 5. Prove that it can be won

Write tests in `trial.test.jac` and run `neojac test`. A `Trial` plays the real scene file by the real rules, with no screen, in a moment. **Never write a harness of your own**, in Jac or in JavaScript.

<!-- example: not checked: these lines are in the starter's `trial.test.jac`, whose names they use -->
```jac
test "the spring throws the hero higher than any jump" {
    (game, trial) = played();
    spring = trial.stage.actors["spring"].at;
    (game.x, game.y, game.z) = (spring[0], spring[1] + 3.0, spring[2]);
    assert trial.until(lambda -> bool { return game.y > spring[1] + 5.0; }, 240);
}
```

`trial.play(ticks, held, move)` holds keys (`["jump"]`) and a stick (`(right, ahead)`, turned by the camera). `trial.until(done, ticks, ...)` plays until something is true. Write one test for each star or goal, one for each jump that must be made, one for losing, and one that plays seeded random keys for a few minutes and checks that the player is never stuck or outside the world. What fails is a fault in the level as often as in the code.

### 6. Play it before you say it is done

With the tools of neojac code:

1. `page` with `do=console`, then `do=errors`: nothing is wrong.
2. `page` with `of=neojac`, `do=click`, `on=Play`: the game takes the whole view. Then `do=hold`, `keys=w`, `ms=1500`, then `keys=w+Space`: the player moves and jumps. Then `look`.
3. Reach each new thing: collect it, land on it, lose to it, win.
4. `observe`: `studio.notice` is empty and `studio.scene.problems` is too.
5. `neojac check` passes.

**Look at the picture and judge it as a player would.** Is the hero in view, does the camera show where to go, does every platform read against the one behind it, can each jump be made? Fix what is not good, then look again.

### 7. Publish it, when the person asks

Save a picture of the game as `cover.png` at the top of the project, and write the listing with `neojac draft <app> --title ... --about ... --tags ...`: it appears in the person's Publish form. They press the button. Read `neojac docs toolchain/publish` first.

## Making it good

- **Moving comes first.** Quick to start and stop, some control in the air, a short hop for a tap and a high jump for a hold, a wide landing. Tune those numbers before you add levels.
- **Give each landmark a colour and a silhouette.** Height, shadow and colour tell the player what can be stood on.
- **Answer every action** with a sound, a squash, a spark or a number.
- **Teach by placing.** Coins mark the way; the first enemy stands where there is room.
- **Original characters, names and levels.** Make the kind of game that was asked for, never someone else's characters.

## A 2D game, or one for the desktop

2D games draw on JacGame's `Canvas` ([a 2D canvas](../../toolchain/code.md#a-2d-canvas)). The same project runs on the desktop: `neojac dev window` opens the starter's program in a Vulkan window. Fog, lamps, textures, skinned models, streaming, physics and network play are in [Making games](../../toolchain/games.md#going-further).
