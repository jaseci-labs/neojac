---
description: Making, testing and sharing a 3D game with jacgame - one program played natively with Vulkan and in a page with WebGPU, its rules, scene file, picture, sound, input and network, tests that play it, its frames measured, and JacGame Studio joined to it.
keywords: game, engine, jacgame, WebGPU, Vulkan, frame graph, player, scene, assets, material, prefab, terrain, animation, navigation, crowd, typeface, sound, Inspector, multiplayer, WebSocket, Level, Rules, Trial, stage, pad, tick, neojac create --game
---
# Making games

JacGame is neojac's game engine. It comes with neojac: a game imports `jacgame`, and nothing is
installed. A game is one program. A desktop runs it as native code and draws with Vulkan, and a
page runs it as WebAssembly and draws with WebGPU: the same rules, scene, shaders, physics and
sound. [JacGame Studio](code.md#jacgame-studio) shows a running game, edits its scene and replays
it.

```sh
neojac create isles --game    # a 3D platformer to change into yours
cd isles
neojac dev isles              # play it in a WebGPU browser
neojac dev window             # play the same program in a desktop window
```

To look at it outside the desktop app, as a script or an agent does, open its address with
[`neojac browse open <url> --webgpu`](browse.md#the-browser), which needs no graphics card.

In the desktop app, choose **New project**, and **A 3D game** in **Start from**.

The project is small enough to read whole. `course.scene` says what is where, `assets/` holds its
materials, models, images and sounds, `parts.jac` says what an
entity can be, `shapes.jac` how it looks, `rules.jac` is the game, `main.jac` runs it,
`page.jac` plays it in a page and `trial.test.jac` tests it.

## A level: `jacgame.level`

A `Level` is a scene file with the meshes it is drawn with. It draws them and makes Studio's edits.

<!-- example: not checked: these lines are in the starter's `main.jac`, whose names they use -->
```jac
glob course: Level = Level(
    "course.scene", models(), kinds=[schema[Block](), schema[Coin]()]
);
```

| Field | Is |
|---|---|
| `file` | The [scene file](code.md#authoring-a-scene), from the project's root |
| `models` | Each mesh the program builds, by the name an entity's `Model` gives. A model file needs no line here |
| `kinds` | The schemas of the project's own components. [The engine's own](#what-an-entity-can-be) are always there |
| `checks` | Functions of the scene that say why an edit is refused, or nothing |
| `fog` | A `Fog` from `jacgame.deferred` |
| `assets` | The [assets folder](#assets), `assets` unless said |

While `neojac dev` runs the game in a window, the level follows its scene file: a save shows within a
second, with no build. A file the game cannot use leaves the scene as it was, and Studio says what is
wrong with it. So does a file that changes while Studio has edits that are not saved. In a page the
file is one the build ships, so a save builds the app again and Studio opens it where you were.

The level stores each mesh once, however many entities draw it. What is added while the game runs
takes room kept for it, and a level that outgrows that room makes more in place. So the number of
entities has no limit to set.

To let others play it, [publish](publish.md) it as a **Browser app**, or with
`neojac publish <app> --browser --game`. Its program and its files are all sent to the player, so it
needs no server.

### Assets

What a scene draws and plays is in the project's `assets` folder. An asset's name is its path there
without its ending: `props/crate` is `assets/props/crate.glb`. Each kind has names of its own, so a
model and its material may share one.

| Kind | Files |
|---|---|
| Models | `.glb`, `.gltf`. Studio turns `.fbx`, `.obj` and `.blend` into `.glb` ([importing](code.md#assets-and-importing)) |
| Images | `.png`, `.jpg`, `.tga`, `.ktx2`, and `.r16` or `.raw` for heights |
| Skies | `.hdr`, `.exr` |
| Sounds | `.wav`, `.ogg`, `.mp3`, `.flac` |
| Fonts | `.ttf`, `.otf` |
| Materials, effects, scenes, moves | `.material`, `.effect`, `.scene`, `.moves`, which are text |
| How a model or a sound is fitted | `.fitting`, `.mix`, which are text beside it |

A KTX2 image is sent to the graphics card in the compressed form that card reads.

A page finds only the files its space ships, so its `jac.toml` names the folder, as the starter's
does:

```toml
[spaces.web]
files = ["course.scene", "assets"]
exclude = ["*.blend", "*.blend[0-9]", "*.fbx", "*.obj", "*.mtl"]
```

`exclude` leaves out what the models were made from, which a game does not read, so players aren't
sent it.

While Studio shows the game, a changed asset is read again within a second. A name that no file has is refused, with
the name.

A **material** is a file of the fields that are not at their usual values:

```toml
format = 1
base = "props/rust"
normal = "props/rust_bumps"
roughness = 0.6
metal = 0.5
```

| Field | Is |
|---|---|
| `color`, `alpha` | Linear red, green and blue, and how solid it is. The `base` image multiplies them |
| `roughness`, `metal`, `occlusion` | From 0 to 1. The `finish` image multiplies them by its green, blue and red |
| `light` | The light it gives off, which the `glow` image multiplies |
| `normal`, `relief` | An image of bumps, and how deep they are |
| `cutoff` | Where alpha is below this there is a hole |
| `blended` | What is behind shows through, by its alpha |
| `twosided` | It is seen from behind too |

An **effect** is a file of a stream of particles, `assets/fire.effect`. Its fields are those of
[`Particles`](#what-an-entity-can-be). Three of them are curves over a particle's life, each up to 11
values evenly spaced from its start to its end: `sizes` and `alphas` multiply `size` and `alpha`, and
`shades` multiplies `color`.

```toml
format = 1
rate = 110.0
life = 0.9
speed = 1.4
size = 0.18
sizes = [0.5, 1.0, 0.2]
color = [1.0, 0.45, 0.1]
glow = 6.0
```

**A model or a sound made elsewhere is fitted without changing its file.** What the game wants of
`hero.glb` is in `hero.fitting`, and of `bell.ogg` in `bell.mix`. The original can then be saved again
from its own tool, and the fit stays.

| File | Field | Is |
|---|---|---|
| `.fitting` | `scale` | How many times the size it was made at |
| | `turn`, `shift` | Yaw, pitch and roll in degrees, and how far its middle moves after that |
| | `materials` | A material for each of its parts, in their order. An empty name keeps the part's own |
| | `solid` | What is bumped into: `mesh`, `hull`, `box`, `ball` or `none` |
| `.mix` | `gain`, `pitch` | How many times as loud, and as fast |
| | `start`, `stop` | The seconds it begins and ends at, and where a loop goes back. `stop` at 0 is its own end |
| | `fade` | Seconds it fades in and out, and over which a loop's ends meet |

[Studio](code.md#one-asset-by-itself) shows each kind of asset by itself and edits all of these.

### What an entity can be

These components are in every scene. The fields of each are in Studio, with what they mean.

| Component | Makes its entity |
|---|---|
| `Model` | A model drawn there, with its own materials, or `material` over all of it, or a `color` over what it has |
| `Light` | A light. With `cone` above 0 it is a spotlight down its own Y axis |
| `Decal` | A material painted down its Y axis, onto everything in a box of its size |
| `Particles` | A stream of particles up its Y axis, of its own values or of an `effect` of the assets |
| `Speaker` | A sound that goes on there, and fades beyond its `radius`. The sixteen loudest are heard |
| `Sky` | The panorama around the scene, which lights it too. Its yaw turns it, and `strength` is how bright it is. `sun` above 0 lights the game from where the image's sun is, in place of the rules' `sun()` |
| `Terrain` | [Ground from a height image](#terrain) |
| `Scatter` | [A model many times over a terrain](#terrain): grass, stones, trees |
| `Instance` | [Another scene, placed here](#scenes-in-scenes) |
| `Animator` | [A character that plays its clips](#characters) |
| `Sequence` | [A path it follows](#paths) |
| `Lens` | [A camera](#films), which sees `fov` degrees from top to bottom |
| `Shots` | [A film](#films) cut from cameras |

### Scenes in scenes

An `Instance` places a scene file of the assets: a lamp post, a house, a whole village. Its entities
come in under the entity that places them, as `post-2/bulb`, and are drawn and played as the scene's
own. A change to the scene's file shows in every place it is in. A scene may place others, but not itself.

```toml
[[entity]]
id = "village"
name = "Village"
at = [400.0, 0.0, 120.0]

[entity.Instance]
scene = "areas/village"
reach = 250.0
```

**`tweaks` is what one copy alone has,** over what its scene says. Each is a line of the entity in
the scene, a component and a field if it is one's, and the value:

```toml
[entity.Instance]
scene = "lamp_post"
tweaks = ["bulb.Light.power = 900.0", "pole.at = [0.0, 1.0, 0.0]"]
```

**`reach` makes a scene an area.** It loads when the camera comes that near and leaves when the
camera is a little farther away than that. Its models are read ahead of time while the game goes on.
Without `reach` it is always there. So a large world is a scene of areas, and
only those near the camera take memory.

A rule that keeps something for each entity hears of both:

<!-- example: not checked: two methods of a game's `Rules`, whose fields they use -->
```jac
override def arrive(stage: Stage, actors: list[Actor]) {
    for actor in actors {
        if "Coin" in actor.parts {
            self.coins[actor.id] = actor.at;
        }
    }
}

override def leave(stage: Stage, ids: list[str]) {
    for id in ids {
        self.coins.pop(id, None);
    }
}
```

Positions are single-precision numbers on the graphics card. At 10 km from the origin they are a
millimetre apart, and at 100 km eight millimetres, where fine motion starts to shake.

### Terrain

A `Terrain` is a square of ground whose heights are an image: a 16-bit PNG, or a `.r16` or `.raw`
file of 16-bit little-endian numbers. Black is the entity's own height and white is its size above that,
so `size = [256.0, 40.0, 256.0]` is ground 256 metres across with hills up to 40.

```toml
[entity.Terrain]
heights = "land"
material = "grass"
paint = "land-paint"
red = "rock"
green = "sand"
repeat = 4.0
```

The `paint` image says where the `red`, `green` and `blue` materials are, and `material` is what is
left. Their images repeat every `repeat` metres. The ground is drawn with fewer triangles from
afar. [Studio's brushes](code.md#terrain) shape and paint it. In a rule,
`stage.ground(id).height(x, z)` is the height at a point counted from the terrain's middle.

A `Scatter` covers the ground around its entity with a model. Its entity can be moved, and what it
scatters follows the ground when that is reshaped.

```toml
[entity.Scatter]
mesh = "grass"
radius = 40.0
density = 60.0
grows = "green"
```

| Field | Is |
|---|---|
| `mesh`, `ground` | The model, and the entity whose terrain it stands on. Without `ground` it is the scene's first |
| `radius` | How far from the entity it reaches. 0 covers the whole terrain |
| `density` | How many there are on 100 square metres |
| `seed` | Another number is another arrangement |
| `size`, `vary` | How large each is, and how much they differ, from 0 to 1 |
| `lean`, `sink` | How much each leans with the slope, and how deep it is in the ground |
| `steep` | The steepest slope it stands on, in degrees |
| `grows` | Which painted ground it stands on: `all`, `bare` for where nothing is painted, `red`, `green` or `blue` |

What is scattered is only drawn. Nothing bumps into it.

### A mesh

A mesh is a `jacgame.mesh.Mesh`, made of shapes:

| Of a `Mesh` | Adds |
|---|---|
| `box(x, y, z, width, height, depth, material)` | A box around that point |
| `ball(x, y, z, radius, material, sides=20)` | A ball around that point |
| `frustum(x, y, z, bottom, top, height, material, sides=24, caps=True)` | A cylinder or a cone that stands on that point, with the radius it has at its bottom and top |
| `vertex(x, y, z, nx, ny, nz, material)`, `triangle(a, b, c)` | Your own points and faces. The front of a triangle is the side its corners' cross product points to |
| `extend(part)` | Another mesh |

## A game: `jacgame.game`

A `Game` opens the window or the page's canvas, runs the rules at a fixed rate, records the input,
draws, plays sound and answers Studio. What is left to write is a `Rules`.

<!-- example: not checked: the starter's `rules.jac` declares this with its imports -->
```jac
obj Steps(Rules) {
    override def begin(stage: Stage);
    override def tick(stage: Stage, pad: Pad);
    override def eye -> Perspective;
    override def goal -> str;
    override def hud(panel: Panel);
}
```

| A rule | Is called |
|---|---|
| `begin(stage)` | At the start, on a restart, on a rewind and after each edit of the scene. It sets everything play changes |
| `tick(stage, pad)` | Once for each step, 60 times a second unless the `Game` has another `hz` |
| `arrive(stage, actors)`, `leave(stage, ids)` | When an [area](#scenes-in-scenes) has loaded, and when it has gone |
| `eye()` | After each step, for the camera. The picture is drawn between the last two |
| `sun()` | For each picture: the light, a `jacgame.camera.Sun`. A bright afternoon unless you say, from behind a camera that looks along +z, so that what faces the player is lit |
| `goal()` | For what the player is to do now, which Studio shows |
| `hud(panel)` | For each picture. A `jacgame.hud.Panel` lies over it, `width` by `height` points of the window: `text(said, x, y, size, color, align)` writes on it in lines `size` points tall, `measure(said, size)` is the width and height that takes, `box(x, y, width, height, color)` fills a part and `canvas` takes any other shape |

**A rewind plays the recording again from `begin`,** so `begin` and `tick` must depend on nothing
but the level and the input: no clock, no unseeded random number, nothing read from the page.

`stage` is the level as the game has it.

| Of `stage` | Is |
|---|---|
| `actors` | Each entity by its ID: `at`, `turn` and `size` in the world, `mesh`, and `parts`, its components |
| `having(name)` | The entities with that component |
| `place(id, at, turn, size)` | Puts one there. `turn` is yaw, pitch and roll in degrees |
| `hide(id)`, `show(id)` | Takes one out of the picture, or puts it back |
| `paint(id, coat)` | Covers its colours with a `jacgame.objects.Coat`, or with `None` uncovers them |
| `light(id, lamp)` | Shines a `jacgame.objects.Lamp`, in place of the entity's own if it has one. `None` puts it out |
| `stamp(id, stamp)` | Marks what lies in a `jacgame.objects.Stamp`. `None` lifts it |
| `emit(id, emitter, at, turn)` | Streams particles from a `jacgame.particles.Emitter`, in place of the entity's own if it has them. `None` ends it |
| `puff(emitter, at, turn)` | Fires an emitter's `burst` once. Nothing in a replay |
| `create(id, mesh, at, turn, size)`, `destroy(id)` | Draws one more thing that no entity stands for, and takes it away |
| `perform(id)` | The [performer](#characters) of an entity with an `Animator` |
| `play(id, at)`, `stop(id)` | Starts an entity's [`Sequence`](#paths) or [`Shots`](#films) from that second, or leaves what it moves where it is |
| `playing(id)` | Whether that goes on |
| `view(id)` | The `Perspective` of a camera that stands where the entity does and looks along its z, with the `fov` of its `Lens`. Of an entity with `Shots`, that of the shot it has reached |
| `effect(name)` | The `Emitter` of an effect of the assets, for `emit` and `puff` |
| `ground(id)` | The [`Terrain`](#terrain) of the entity |
| `solid(besides)` | The triangles of everything that stands in the scene, but the ids in `besides`. [Finding a way](#finding-a-way) is made of them |
| `sound(name, at, volume, radius, pitch, room)` | Plays a sound of the assets once, at a place or, without `at`, at the listener. Silent in a replay |
| `tone(pitch, to, seconds, wave, volume, after)` | Plays a note, sliding to `to`. Silent in a replay |

`pad` is one step's input. `move_x` and `move_y` go from -1 to 1, from a stick or from the keys bound
to `left`, `right`, `ahead` and `back`. `look_x` and `look_y` are how far the mouse was dragged.
`held`, `pressed` and `released` take the name of any other key.

<!-- example: not checked: these lines are in the starter's `main.jac`, whose names they use -->
```jac
with entry:__main__ {
    Game(
        Steps(),
        course,
        {"KeyW": "ahead", "KeyS": "back", "KeyA": "left", "KeyD": "right", "Space": "jump"},
        "Sunny Steps",
    ).run();
}
```

The keys are the codes a browser gives them (`KeyW`, `ShiftLeft`, `ArrowUp`), on a desktop too. A game controller works with no
code: its left stick moves, its right stick looks, and `buttons={0: "jump", 9: "pause"}` of the
`Game` names what its buttons do.

The picture has as many pixels as the window, or the element of the page that holds it, and follows
its size once it has stood still for 0.15 seconds. Until then the last picture is fitted into it. On a
display with several pixels to a point, `density=2.0` of the `Game` is the most it draws to one across
and down: `density=1.0` draws a quarter of the pixels, for a graphics card that is slow for its
display. `width=1280` and `height=720` are the points the window opens with.

A key bound to `pause` pauses, one bound to `restart` begins again, and one bound to `fullscreen`
fills the screen or leaves it. Positions are metres with y
up. Yaw 0 looks along +z and grows toward +x.

### In a page: `jacgame.player`

The page's own code is one call. `web` is the WebAssembly space of the game's program:

<!-- example: not checked: these lines are the starter's `page.jac`, in a browser space -->
```jac
import from jacgame.player { play }

with entry {
    await play(window, "web", document.getElementById("root"));
}
```

| Of `play` | Is |
|---|---|
| `window`, the space, the element | What plays, and what its canvas is put in |
| `args` | The program's arguments. `asked(window, ["race"])` takes them from the address: `?race=5` gives `["--race", "5"]` |
| `stick` | `True` makes a touch on the left half of the picture the controller's left stick, and a tap on the right half its first button |

`archwire.jac` gives the program two spaces, one for each target, and an app for each:

<!-- example: not checked: these lines are the starter's `archwire.jac` -->
```jac
graph spaces {
    space desktop: native { entry main; }
    space web: wasm { entry main; }
    space page: browser { entry page; }
    app isles { serve page, web; }
    app window { run desktop; }
}
```

The canvas has the keys while it is focused, as it is when the game starts, so a field elsewhere in
the page can be typed in. A page inside another takes the keys only if it already has them, so a game
that starts again beside what somebody is typing leaves them there. When the game ends, a click plays it again from the beginning. A page that
does more than play hosts the player itself: `player = Player(window, element, titled=shown)`,
`await player.play("web")` and `player.stop()`, where `titled` is told each title the game gives its
window. `play` raises if the program stopped with an exception.

The program reads the files its project ships by their paths, as it does on a desktop, and finds
[a game server](code.md#hosting-a-native-race) by its address.

### What a rule gives back or paints with

Angles here are radians. `place` and the scene file take degrees. Colours go from 0 to 1.

| Made with | Its fields, with what they are unless said |
|---|---|
| `camera.Perspective` | `x`, `y`, `z`, `yaw=0.0`, `pitch=0.0`, `fov=1.0`, `near=0.1`, `far=1500.0`. A positive pitch looks up |
| `camera.Sun` | `azimuth`, `elevation`, `power=6.0`, `red`, `green`, `blue`, `haze=0.007`, `radius=120.0`, `center_x`, `center_y`, `center_z`. Shadows reach `radius` metres around the centre |
| `objects.Coat` | `red`, `green`, `blue`, `roughness=0.65`, `metal=0.0`, `emission=0.0`, `amount=1.0`. `amount` is how much of the mesh's own colours it covers, up to 1.0 |
| `deferred.Material` | `red`, `green`, `blue`, `roughness=0.65`, `metal=0.0`, `emission=0.0` |
| `objects.Lamp` | `x`, `y`, `z`, `reach`, `red`, `green`, `blue`, `radius=0.1`, `shadow=False`, `aim=(0.0, -1.0, 0.0)`, `inner=0.0`, `outer=0.0`. A spotlight has an `outer` angle above 0 |
| `particles.Emitter` | `rate=20.0`, `burst=0`, `life=1.0`, `speed=1.0`, `vary=0.25`, `spread=0.3`, `radius=0.0`, `pull=(0.0, 0.0, 0.0)`, `drag=0.0`, `size=0.1`, `sizes=[1.0]`, `color`, `shades=[]`, `alpha=1.0`, `alphas`, which fades it out, `glow=0.0`, `stretch=0.0`, `spin=0.0`, `bounce=-1.0`, `softness=0.2`, `surface=None`, `columns=1`, `lines=1` |
| `objects.Stamp` | `surface`, `matrix`, `opacity=1.0`. The matrix places a box from -1 to 1 that is painted down its Y axis |
| `deferred.Fog` | `distance`, `density`, `base_y=0.0`, `scale_height=10.0`, `albedo=0.9`, `anisotropy=0.55` |

### Text

Until a game names a font, `text` draws with a small pixel font of letters, digits and basic
punctuation. `Game(..., font="fonts/Geist")` draws with `assets/fonts/Geist.ttf` or `.otf`, sharp at
every size. Use `jacgame.font.Typeface(data)` for the same letters on a canvas of your own.

- The pixel font raises `ValueError` for a letter it lacks. A font file draws its own empty box there.
  `Typeface.lacks(text)` is the letters of a text it has none of, and Studio says when a game writes one.
- One picture holds at most 512 different letters.
- Letters are drawn left to right with the font's kerning. Scripts whose letters join or change
  shape with their neighbours, such as Arabic and Devanagari, are not laid out.

### Characters

A model with a skeleton moves when its entity has an `Animator`. With `clip` it repeats that clip,
and with neither field set its first one. With `moves` it plays the acts of a file, `assets/hero.moves`:

```toml
format = 1
start = "walk"
feet = ["LeftFoot", "RightFoot"]
hips = "Hips"

[[act]]
name = "walk"
by = "speed"
clips = [["Idle", 0.0], ["Walk", 2.0], ["Run", 6.0]]

[[act]]
name = "jump"
clip = "Jump"
loop = false

[[turn]]
to = "jump"
when = "jump"
fade = 0.1

[[turn]]
from = "jump"
to = "walk"
when = "done and speed < 9"
```

An act plays one clip, or blends several by a value of the game's. A turn goes from one act to another
when what it says holds. With no `from` it goes from any act. `when` joins its terms with `and`: a cue, `not` a value, a value compared
with a number, or `done`, the end of an act that does not loop. A rule sets the values:

<!-- example: not checked: these lines belong in a game's `tick`, whose fields they use -->
```jac
hero = stage.perform("hero");
hero.values["speed"] = self.speed;
if pad.pressed("jump") {
    hero.cue("jump");
}
hero.gaze = Gaze("Head", self.friend);
hero.goals["RightHand"] = Goal(self.lever, weight=0.8);
hero.floor = lambda (x: float, z: float) -> float { return self.land.height(x, z); };
```

| Of a `jacgame.poses.Performer` | Does |
|---|---|
| `values` | The numbers that `by` and `when` read |
| `cue(name)` | Says something once, for a turn to take |
| `goals` | Bends the two joints above a joint so that it reaches a `Goal`: a hand to a lever. `pole` is where the elbow or knee points |
| `gaze` | Turns a joint to look at a point, up to `limit` radians |
| `floor` | The height of the ground at x and z. The `feet` of the moves file stand on it and the `hips` follow |
| `stride` | How far an act that travels went in this step |
| `over` | Another performer for a joint and all under it: arms that wave while the legs walk |

A clip moves the joints, and the rules move the entity at the speed the clip was made for. For a clip
that itself goes somewhere, a roll or a climb, name the joint that carries the body in the moves file, `root = "Hips"`, and
give the act `travel = true`. The entity then goes over the ground, and turns, as that joint does, and the
pose stays over it. Height is left in the pose. A rule that moves its character through the world with a
`Character` or `stage.place` takes the same movement from the performer: `stride` is a `Transform`, this step's way from where
the entity stood.

### Paths

A `Sequence` carries its entity through keys: a lift, a door, a camera. Each key is ten numbers:
its second, then the position, turn and size there, as the entity's own are written. What is under the entity
goes along. It starts by itself unless `auto` is `false`, and `stage.play(id)` starts it then. `loop`
begins again after the last key. In Studio the [timeline](code.md#a-sequence-or-a-film) sets the keys.

`eases` says how it goes on from each key, one word for each:

| `eases` | From that key to the next |
|---|---|
| `smooth` | Through both without a corner. A key with no word is this |
| `linear` | At one speed |
| `in`, `out`, `both` | Starting slowly, stopping slowly, or both |
| `hold` | Stays, and jumps to the next at its second |

### Films

A `Lens` makes its entity a camera. A `Shots` cuts from one to the next: `cuts` is the second each shot
begins at and `cameras` the entity it is seen from. A camera moves if it has a `Sequence`. `tracks` are
what else keeps the film's time: a door that opens in it, a boat that passes.

```toml
[[entity]]
id = "wide"
name = "Wide"
at = [0.0, 6.0, -14.0]
turn = [0.0, 15.0, 0.0]

[entity.Lens]
fov = 40.0

[[entity]]
id = "opening"
name = "Opening"

[entity.Shots]
cuts = [0.0, 3.5]
cameras = ["wide", "close"]
tracks = ["door"]
```

A rule plays it with `stage.play("opening")` and returns `stage.view("opening")` from `eye` while
`stage.playing("opening")`. It ends when the last of its tracks does, or at `length`.

### Finding a way

`jacgame.navigation` finds ways through a level of floors, stairs and bridges. A `NavMesh` is made
once from triangles, for a `Build`: how wide and tall the walker is, and how high a step and how
steep a slope it takes.

```jac
import from jacgame.game { Stage }
import from jacgame.navigation { Build, Crowd, NavMesh }

obj Guards {
    has ways: NavMesh,
        crowd: Crowd,
        keys: dict[str, int] = {};

    def tick(stage: Stage, dt: float) {
        self.crowd.tick(dt);
        for (id, key) in self.keys.items() {
            stage.place(id, self.crowd.read(key).at);
        }
    }
}

def guards(stage: Stage, ids: list[str], post: tuple[float, float, float]) -> Guards {
    (points, corners) = stage.solid(ids);
    ways = NavMesh(points, corners, Build(radius=0.4, height=1.8, climb=0.4));
    crowd = Crowd(ways, capacity=len(ids));
    made = Guards(ways, crowd);
    for id in ids {
        made.keys[id] = crowd.add(stage.actors[id].at, speed=3.0);
        crowd.send(made.keys[id], post);
    }
    return made;
}
```

| Of a `NavMesh` | Is |
|---|---|
| `route(start, goal)` | A `Route`: its `points`, and whether it is `whole` or ends as near as one can come |
| `nearest(at)` | The point to stand on nearest to a place, or `None` |
| `sight(start, goal)` | How far a straight walk gets, and whether it arrives |
| `wander(around, radius, seed)` | A place that can be reached near another. One seed gives one place |
| `block(at, half, yaw)`, `unblock(key)` | Closes a box of the way, as a shut door does, and opens it. Only the tiles it touches are made again |
| `link(start, goal, both)` | Joins two places that no floor joins: a ladder, a jump |

A `Crowd` moves many walkers round each other. `send(key, goal)` gives one a goal, `steer(key, velocity)` a direction,
`halt(key)` stops it, and `read(key)` says where it is, how fast it goes, how far it has `left` and
whether it is `lost`. Advance it by the game's step in `tick`, and a rewind gives the same walk. Make the mesh and
the crowd in `begin`, and call `close()` on those they replace.

## A game played by a test: `jacgame.trial`

A `Trial` plays the real level by the real rules with no screen, so a test can win a level, lose
it, and find a jump that cannot be made. A minute of play takes a moment. The starter's `trial.jac`
makes one:

<!-- example: not checked: these lines are in the starter's `trial.jac` -->
```jac
impl played -> tuple[Steps, Trial] {
    rules = Steps();
    return (rules, Trial(rules, course, KEYS));
}
```

Its tests are in `trial.test.jac`, and `neojac test` runs them:

<!-- example: not checked: these lines are in the starter's `trial.test.jac` -->
```jac
test "the hero lands on the course and can run to a coin" {
    (game, trial) = played();
    assert trial.until(lambda -> bool { return game.standing is not None; }, 120);
    assert trial.until(lambda -> bool { return game.count > 0; }, 300, move=(0.0, 1.0));
}
```

| Of a `Trial` | Is |
|---|---|
| `play(ticks, held, move, look)` | Plays that many steps with the named keys held. `move` and `look` are the pad's |
| `until(done, ticks, held, move, look)` | Plays until `done()` is true, for at most `ticks` steps. Answers whether it came |
| `restart()` | Begins again from the scene as it is now |
| `stage`, `pad`, `tick` | The level as the rules have it, the input, and the steps played |

To test one part of a level, put the player there by setting the rules' own fields, and play on.

## Going further

The guides to each part are in [JacGame Studio](code.md#jacgame-studio) and the sections after it.
What follows is what to check when a game uses them.

### The example games

`examples/` in the source checkout holds complete games, each one program for both targets:
`starcatch` is 2D, `cube_shooter` a first-person arena, `greywake` a harbour with a race and a
flight, and `perihelion` a GPU simulation.

### A native game with a separate JacGame package

For a standalone native client, run `neojac build libjacgame` in the
`jacgame/` project. Copy the entire `dist/libjacgame-<platform>` directory
beside the game project as `installed`. Declare
`jacgame = { path = "../installed" }` under `[packages]` in the game's
`jac.toml`. Match the producer's compiler ABI and target. Import the
services you need, for example `import from jacgame.play { Clock, Tape }`.

Build the game with `--program --explain`. Verify its JacGame units say
`took package`, then run the executable without Studio and check a recorded
input sequence at a fixed tick. If the game also uses `jacgame.studio`, test
the same sequence through [Studio inspection](code.md#studio-wire-contract).
Keep the [JacGame distribution](packages.md) intact when it moves.

### Checking what a game draws

Look at the same view on both targets. `neojac browse open <url> --webgpu` and `neojac browse
screenshot` show the page's. Compare them at the same tick and with the camera's history reset, and
allow a step of rounding between two devices. The Greywake example in `examples/greywake/README.md`
gives the 720p reference shots and budgets. For a native 1080p timing run, build `beacon` with
`--program --release` and pass `--width 1920 --height 1080` to the executable.

For a native GPU game, start with `examples/perihelion` and
[Connecting a native viewport](code.md#connecting-a-native-viewport).
On macOS verify the Vulkan loader and MoltenVK are installed before testing.
Keep simulation buffers on the device across compute and draw passes. Inspect the
bindings and per-pass timings in Studio. Advertise only commands the game can
execute. Verify both standalone play and the desktop viewport, including pause,
resize, selection and stopping. Test shader output against known data before
measuring a release build on the target GPU.

For an indexed 3D scene, use the native **beacon** app in
`examples/greywake`.
Build a mesh with linear colors and normals. Decode PNG or JPEG textures
with `jacgame.image.decode` and specify a decoded byte budget. Bind color
textures as sRGB and data textures with `srgb=False`. For a painted model
beside a streamed landscape, give the terrain `Mesh.charts` coverage on
the landscape alone. Check the model when a tile is evicted. Use `objects.light` for local
illumination. Inspect **Lamps** in World for the pass that adds them.
Use `shadow=True` for a light that needs shadows. Inspect the six
**Lamp shadow 1** passes and check their cost in Build. Verify light reach and color transfer with bloom disabled first.
Schedule deformation kernels in
`deferred` before the shadow and surface passes. Include each deformation’s
maximum displacement so culling covers the animated geometry. For a rigged
mesh, follow the [skeletal animation guide](code.md#skeletal-animation).
Expose the local pose with `jacgame.studio.joint_state`. Compare the inspector
with the rendered mesh after seeking between keys and returning to the
original frame. Check that parent indices, clip time and weights match.
Inspect the attachment formats in World. Check **Near shadows** against **Sun shadows**
as a caster crosses the inner map boundary. Test small camera moves with
a fixed light to catch shimmer. With `shadow_page` enabled, inspect
**Shadow page 1** and the other eight layers in Build. Move the camera
across a grid line under a fixed sun. Check for seams and measure the
additional passes with the actual animated scene.
For sunlit mist use `fog=Fog(distance=105.0, density=0.0038)` in
`deferred`. Check the air in a shadow, then hide the caster without
moving the camera. Compare distant silhouettes and nearby objects. Read
fog timings under **Build**. For a lamp check **Fog scattering** in World. With the sun off, place a blocker between
the lamp and mist, then hide it and compare the same camera. Decrease `Sun.haze` if the
combined extinction washes out distant landmarks.

For dense opaque scenes, try `occlusion=True` in `deferred`. Inspect
`gpu.drawn("Occluder depth")` and `gpu.drawn("Geometry")`, the clusters each draws, on
the same frame. Hide a blocker, move the camera past an edge and compare
each capture with culling disabled. Include all depth passes when deciding
if the saved shading work justifies the cost. For **Contact shadows**, check that a
small raised object darkens the floor opposite the sun, that turning
the sun moves the shadow and that hiding the object clears it. Use `Camera.bloom = 0.0` when testing
whether a material change stays within a particular surface. Restore the
lens settings for the final capture. To verify bounced light, pass
`probes=Probes()` to `deferred` and place an emissive panel beside a neutral floor.
Draw a few hundred frames so that the probes settle. Hide the panel and check that
the color cast disappears. To check **Screen reflections**, set
`reflection_length` to the desired reach in world units. Use a smooth
metallic plane, then a rougher one. Check that a hidden object leaves
the original sky reflection and that a visible reflected edge softens
with roughness. A source outside the viewport cannot contribute
to this screen-space pass. The probes see such a source: put a colored
wall in sunlight just beyond the camera frame, then hide the wall and
verify that the floor loses its tint. Close a room and verify that it goes dark. Check saved views from more than one camera position and capture the
same poses on each device with the built program's `--capture` option.
Use `jacgame.play.Clock` to advance simulation independently of rendering
and `Tape` to replay inputs. Verify the final state after rewinding through
a checkpoint. Render comparisons offscreen with `present=False`.
For [rigid bodies](code.md#simulating-rigid-bodies), use
`jacgame.dynamics.World` in the native game or simulation service. Advance
it once per fixed tick, drive rigid mesh transforms from body poses and
check a fast impact against thin geometry with continuous collision.
When rendering between ticks, use `Motion.blend` for the displayed pose.
Record the exact sample position with the camera and check that replaying
a take between ticks reproduces its pixels without moving the playhead.
For temporal rendering, give each camera its own `Temporal()` and advance
it once per submission. Reset the history on both the camera and the GPU
at a cut. Compare fixed sample counts at the same simulation tick. Move
a foreground object away and check the exposed background for trails.
For [cooked meshes](code.md#cooking-and-loading-meshes),
capture matching frames from generated and packed assets. Compare them on
each target. Inspect mesh sizes and swatches in Assets, and budget for the
largest decoded entry and any caller-held references. Partition opaque
parts before giving them levels of detail. Inspect the clusters of each level in
Assets. Leave order-sensitive triangles in their authored order.
For [multiple levels of detail](code.md#selecting-detail-on-the-gpu),
check the geometry and shadow at the exact transition and from both sides.
For adaptive static geometry, partition with a positive `max_error`
before cooking. Inspect **Adaptive geometry** in Assets. Compare patch
edges at different zoom levels and match the cooked and source views.
Verify that the combined buffer cost fits the device budget. For
[hierarchical detail](code.md#combining-distant-objects),
check both zoom and distance. Verify that parent geometry never overlaps
active child draws in the main view or the shadows.
For a [streamed landscape](code.md#streaming-a-landscape),
inspect the queue and both page counts in Build while crossing cells.
Check the proxy before a load, after eviction and when the pool fills.
Wait for residency before offline captures and compare them to the fully
loaded scene. Include staging memory in the device measurement.
For a [moving mesh](code.md#moving-a-mesh-along-a-route),
verify the route against the actual terrain, include hull clearance, and
check cinematic camera clearance throughout the shot.
For a [network race](code.md#hosting-a-native-race), run
a headless server and two clients on loopback. Compare authoritative
checkpoint ticks with both clients. Check the lobby, disconnect during a
run and use **Leave race** to replay confirmed input. Hide absent actors
in both the camera and shadow passes and check the cockpit at close range.
For a [skinned model](code.md#skeletal-animation), load the
glTF with `jacgame.assets.import_figure`. Inspect the parent
order, then check a pose between keys against the source animation.
Compare positions, normals and the previous pose on Vulkan and WebGPU.
For painted meshes, supply sidecar images by URI or embed them in the
GLB. Compare the **Base color maps** previews with the layer numbers
on the materials in **Assets**. Inspect UV seams, check a plain triangle alongside
two different layers and verify the cooked appearance on both targets.
For [sequences](code.md#scrubbing-a-native-sequence), use
`jacgame.animation.Track` with an independent clock. Check that a frame
exported offline matches its Studio take at the same tick.
For [spatial audio](code.md#playing-spatial-audio), update
the listener from the active camera. Reset the mixer on seek and keep
offscreen comparisons silent. Test placement with offline stereo samples.
