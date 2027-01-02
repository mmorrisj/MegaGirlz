# MegaGirlz (working title)

A side-scrolling, single-player action platformer built in **Godot 4**, in the spirit of Mega Man. The player controls a team of three robotic sisters, **Gigi**, **Evie**, and **Lucy**, swapping between them on the fly to use each one's unique ability. Local co-op may come later.

## Concept

Dr. Vale built the Heart, one great machine that kept every robot kind, and three daughters who each carry a spark of it. Then a masked stranger called Hush broke the Heart into three pieces and took Dr. Vale. Every robot turned hostile, except the sisters, whose own sparks kept them free. They fight through the stages to win back the pieces and find her. Each stage holds one piece (`heart_piece` on its `StageInfo`), and stage select shows the Heart filling up. The opening (`scenes/ui/opening_story.tscn`) tells this before the title; its lines and timing are editable in the Inspector, and any button skips it.

One sister is on stage at a time; the player swaps instantly to whichever sister's ability fits the moment, so combat and traversal reward combining their abilities.

| Sister | Ability | Signature color (placeholder) |
|---|---|---|
| Gigi | Sword; dash (ability button); rising slash (up + attack on the ground) | Cyan |
| Evie | Shuriken, thrown level, up or diagonally (hold up) (ranged); slide (ability button) | Magenta |
| Lucy | Sword; double jump, then attack for a smash (plunge + shockwave); rope swing from grapple points | Amber |

Abilities are not designed yet. They will be tuned to fit each sister's personality. Each sister has her own palette and an emissive element (core, visor, or arm cannon) in her signature color, so the player always knows who is on stage. The prototype uses one base sprite (the Magic Cliffs heroine) recolored per sister: outfit and sword slash in her signature color, plus her own hair color. Each sister also has her own hairstyle so she reads by silhouette, not just color: Gigi long loose hair, Evie a braid with bangs, Lucy a short bob.

## Core design decisions

- **Side-scrolling action platformer.** Run, jump, and fight with a sword, closer to *Mega Man Zero* than classic Mega Man. Each sister's unique ability adds her ranged or movement option.
- **Single player with instant sister swapping.** Swapping is the core mechanic: the next sister appears in place, keeping position and momentum (even mid-jump), with a short teleport-beam flash.
- **Local co-op deferred, not ruled out.** Input already goes through a per-player layer and characters are decoupled from who controls them, so 2–3 player co-op on one shared screen can be added later without a rewrite. No online multiplayer and no split-screen.
- **Fixed-screen and horizontal scrolling sections.** Stages mix screen-sized rooms with scrolling sections, like Mega Man. Scrolling sections show off layered parallax backgrounds (`Parallax2D`). The camera scrolls in whole pixels and never zooms (zooming makes pixel art shimmer).
- **Modern pixel art.** Detailed sprites combined with modern effects: HDR glow, dynamic 2D lights, particles, and parallax backgrounds (think *Dead Cells*, *Katana Zero*). Prototype with free/CC0 packs; final heroes likely commissioned.
- **Game feel is a priority.** Hit-stop, screen shake, hit flash, squash and stretch, slash effects, and particle effects are core features, not polish.
- **Family-friendly difficulty.** Assume younger players, with forgiving fail states. Tune once playtesting starts.

## Art direction

- **Internal resolution: 480×270**, integer-scaled (4× to 1080p).
- **Character size: about 40–48 px tall.**
- **Tile size: pick one (16×16 or 32×32) and keep every pack consistent with it.** Do not mix artists' styles in the same scene.
- **Glow:** HDR 2D (Project Settings > Rendering > Viewport > HDR 2D) plus a `WorldEnvironment` with glow. Sprites glow when their `modulate` goes above 1.0. Keep the glow threshold high.
- **Lighting:** `PointLight2D` with normal maps and a dark `CanvasModulate`. Most packs lack normal maps; generate them with a tool such as Laigter.
- **Emissive layers:** when commissioning, ask for each sister's glowing parts on a separate layer.

## Tech stack

- Engine: Godot 4.x (stable), GDScript
- Renderer: **Forward+** (HDR 2D requires Forward+ or Mobile)
- Map editor: Godot's built-in `TileMapLayer` (Tiled optional)
- Sprite editing: Aseprite, plus a small Python build script (see *Sister sprites*)
- Input: keyboard or game controller (per-player input layer, ready for co-op later)

## Roadmap

### Milestone 1: Vertical slice
1. One sister running, jumping, and shooting in a test room, with keyboard input and placeholder CC0 art.
2. Game feel pass on the basics: screen shake, muzzle flash, shot impact sparks, jump and land squash and stretch.
3. Sister swapping: three sisters, instant swap with a beam flash, per-sister palettes.
4. Controller support for the single player (auto-detect the first connected controller). (Done: player 1 plays on the keyboard and the first connected controller at the same time; plugging one in or out rebinds it.)
5. Camera: horizontal scrolling sections and fixed-screen rooms with transitions. (Done: a level's `RoomCamera` holds `CameraRoom` nodes; walking from one room into the next freezes the game, scrolls the screen and walks her in, Mega Man style. Magic Cliffs scrolls up to the boss door, then scrolls over to the one-screen boss room. Rooms can also be stacked: dropping off a ledge scrolls down at once, and climbing scrolls up when she lands. Neon City's tower uses it.)
6. Visual pass: HDR glow, one dynamic light, parallax background. (Done: glow on slashes, beams, afterimages, sparks, and shuriken, which also carry a light. Desktop only; the web build has no glow.)
7. One enemy type (with hit flash and hit-stop) and each sister's signature ability. (Done: the patrol bot, placeholder art drawn in code; every sister attack damages it through reusable `Hitbox`, `Hurtbox`, and `HealthComponent` nodes.)

### Later
- ~~Sister health, damage from enemies, and respawn~~ Done: each sister has her own health (pips top-left); a knocked-out sister drops out and the next takes over; a knockout leaves a white flash and a ring of sparks in her color; a full team wipe respawns at the last checkpoint at full health after a short pause; pits cost 1 health and return you to the checkpoint; floating hearts restore 1 health (left alone at full health), and defeated bots sometimes drop one
- Local co-op for 2–3 players (drop-in/drop-out, catch-up rule for players left behind)
- Bosses, more stages, stage select (stage select is in: START opens it, NEW GAME on the title clears the saved progress after asking, left and right choose, jump starts, pause goes back. Each stage is a `StageInfo` in `assets/stages/`, listed on `scenes/main.tscn`; its picture comes from `tools/capture_stage_picture.gd`. The second stage, Sunset Harbor, runs from a dock through a crane yard and rooftops to a door, with an optional heart for each sister's special move, and its boss guards the door: the harbor crane, which follows her along a rail, slams its claw into the deck (where it sticks: the opening to hit back) and drops shipping containers, two in a row below half health. Gigi's rising slash and Lucy's smash do triple damage to the stuck claw and shake it loose; Evie's shuriken does double while it carries a container and makes it let go early (designs in `docs/superpowers/specs/`). The third stage, Neon City, runs from its streets up a three-screen tower and over the rooftops to a door, with an optional heart for each sister. Its boss, the living billboard, is a masked face that jumps between three hanging screens: it aims a beam and fires a bolt along it, sends a wave of light along the roof, then glitches while its screen drops within reach (the opening). Below half health it fires two bolts a turn. Gigi's rising slash (triple) and Evie's shuriken (double) while it aims also stop the bolt; Lucy's smash does triple to the dropped screen. Before the harbor's pier comes the cargo hall (`CargoRoom`, one per screen, four in all): a `ConveyorBelt` drags her back to a `CargoPress`, and pulls in the air too until she lands elsewhere. Crates (`CrateChute`) ride the first belt; the second needs Evie's slide, then Gigi's dash. The third belt is too fast to outrun until Evie's star turns it round for five seconds (`StarSwitch.belt`), and Lucy swings on over the water. The last one speeds up once someone is on it; Lucy swings up to a second belt, Gigi dashes through its wall of light, and `CargoHall` sounds a horn and stops it all. `?room=belt` on the website starts right there; its pictures come from `tools/backgrounds/build_cargo_hall.py`. The tower is climbed on `NeonSign` platforms, which hold her while lit and drop her when dark; keep them over something safe to land on. After the first rooftops comes the sky run (`SkyRun`, one per leg): the screen moves right by itself over flying vehicles (`FlyingVehicle`) with nothing below, never lets her run off its right edge, and catches her at its left. Each leg needs all three sisters: a billboard on a truck to slide under or signs over the gap that a star lights for good, swings from cranes, and barriers to dash through. Bikes and faster buildings (`SkyTraffic`) make it feel quick. A miss restarts only that leg, from the repair post in front of it. `sky_room.tscn` starts right there (`?room=sky` on the website). Its street tiles, sky and vehicles are made by `tools/backgrounds/build_neon_city.py`. The final stage is The Heart: `needs_whole_heart` on its `StageInfo` keeps its card off stage select until all three pieces are won, and it holds the tower's lobby, a one-screen room for each sister whose obstacles only her moves open (`AbilityLock` opens for one named attack; `SisterMark` shows whose it is), a timed climb, and Hush. She fights in the three sisters' styles, each announced by a beam and outline in that sister's color and a pose of its own; answering with the next sister hurts most (Evie's stars after Gigi's style, Lucy's smash after Evie's, Gigi's dash after Lucy's), and below half health she links two styles. Beaten, she kneels, her mask falls and the sisters' sparks light the Heart. Then the ending is told on the opening's screen (`StoryScreen` is shared by `OpeningStory` and `EndingStory`) and the credits roll beside all four sisters at sunrise (`CreditsScreen`); from then on Hush stands with them on the title. The roof is one scene for both, `scenes/ui/rooftop.tscn`. In the climb (`RisingDark`) the tower goes dark from below and the screen rises at a steady 24 px/s with a countdown; its obstacles and moving ledges are a scene of their own (`rising_dark_obstacles.tscn`), made anew for each try. The stage's checkpoints are `RepairPost`s, which bring the whole team back at full health. The climb and the fight have songs of their own (`HeartTower` picks which plays): the climb's starts its last chorus as the countdown turns red at ten seconds, so change `climb.tres` along with the climb's speed; Hush's is the title's tune gone dark, and it is silent just before and after her. Its wall and columns are drawn by `tools/backgrounds/build_heart_tower.py`. The name on the title screen is our own lettering, drawn by `tools/title/build_logo.py`. The harbor's background layers are made from the pack's picture by `tools/backgrounds/split_bay_area.py`; a second enemy is in: the turret bot, which charges and fires slow pellets; a third is the swoop bot, a flyer that hovers out of a ground slash's reach, warns with its eye, then dives at a sister standing on the ground and rests a moment afterwards; Magic Cliffs now ends in a boss room on the bridge and tree island: walking in seals the gates, its health bar fills up, and the Guardian wakes (every boss makes this entrance, and READY flashes as each stage starts); it alternates pellet volleys with leaps and gets faster below half health. Each sister has a weakness to exploit: Lucy's smash does triple damage; Evie's shuriken into the cannon while it charges does double and jams the volley; and right after a leap it is dazed (its visor dims) and Gigi's dash through it does triple. Weakness hits freeze the game a little longer, throw white sparks and play their own sound; a team wipe resets the fight, and beating it shows Stage clear)
- Gadgets: robotic attachments a sister picks up and can use a few times (the first, the cannon arm, is in a cave before the Magic Cliffs boss, with three shield bots and a wall of cracked rock (`CrackedRock`) only it opens, hiding a heart. Nothing on the way through needs it. Between the last robot and the rock the cave drops over five screens in an avalanche (`Avalanche`): the floor gives way and rock comes down after her while the screen follows her down; `speed` and `longest_lead` set how hard it presses, and being caught costs 1 health and starts it over. On the way are broken ledges, rubble (`Rubble`), boulders (`FallingBoulder`), cracked floor (`CrumblingFloor` with `underfoot`) and an obstacle for each sister's ability, marked with her name: two slabs only Evie slides under (`SlideDuct`), two walls only Gigi's dash breaks (`EnergyBarrier`, both with `rock` on) and three cave-ins (`CaveIn`) only Lucy's rope crosses, the last two with one swing after another; a fall costs 1 health and puts her back on the ledge. All of it is in `scenes/levels/avalanche_obstacles.tscn`, made anew for every try. See the [design](docs/superpowers/specs/2026-12-30-avalanche-design.md). Each gadget is a `GadgetKind` in `assets/gadgets/` plus a `Gadget` scene in `scenes/gadgets/`; a `GadgetPickup` hands it to the sister's `GadgetSlot`. The cave is painted with single tiles (the `Cave` source of the Magic Cliffs tileset), which `tools/backgrounds/build_cave.py` makes from the pack's rock. To practice on one shield bot, open `scenes/levels/shield_bot_room.tscn` and press F6. Next: a playtest, then maybe a rocket pack and a rocket board. See the [design](docs/superpowers/specs/2026-12-30-gadgets-design.md))
- Commissioned sister sprites
- Audio (sound effects started: each is an `SfxRecipe` in `assets/audio/sfx/`, a few sfxr-style numbers synthesized in code, so there are no audio files to license and every sound is tunable in the Inspector; an `SfxPlayer` node plays one when a signal fires), music (started: each song is a `ChiptuneSong` in `assets/audio/music/`, written as text, one line of notes per channel on a 16th-note grid, e.g. `E5 . E5 . A5 - - .` where `.` rests and `-` holds, with square, triangle and noise voices like an old console, synthesized in code; a `MusicPlayer` node loops it. A song can have an intro that plays once, and the stages' songs are built in the background while the title shows (by `SongBuilder`, on a thread or, in the web demo, which has none, in slices of 4 ms a frame). The title and all three stages each have a song, and the stage music fades out when the boss falls), saving (started: cleared stages are remembered in `progress.json` in Godot's user data folder, e.g. `%APPDATA%\Godot\app_userdata\MegaGirlz` on Windows; delete it to start over. In the editor, Project > Open User Data Folder opens it. The volume settings are next to it in `settings.json`). Menus started: the game opens like an old console game, with the camera climbing a skyscraper to the three sisters, their hair in the wind (`WindHair`), and the title landing as its song kicks in; any button skips it, and it plays once per run (`scenes/main.tscn` is the entry point: `Main` shows the title, stage select or a stage), pause opens a menu over the stage (resume, restart stage, options, quit to title), OPTIONS there and on the title sets the music and sound volume (each an audio bus in `default_bus_layout.tres`), and clearing a stage returns to stage select, which marks it CLEAR
- ~~Export builds~~ Done for desktop: see [Desktop builds](#desktop-builds). (The web build exists too, but it uses the Compatibility renderer, which has no HDR 2D glow.)

## Assets and licensing

Prototype with free/CC0 packs (e.g. ansimuz's *Mega Bot* and *Warped* series on itch.io). "Free" is not always CC0: check every license.

Purchased assets are **not** redistributable. Before committing any art or audio:

1. Confirm the license allows commercial use and modification.
2. Save the license and receipt in `licenses/<pack-name>/`.
3. Add the pack to `CREDITS.md`, including any required attribution.

**Keep this repository private** while it contains purchased assets, or store them outside git (e.g. a private asset bucket or Git LFS in a private repo). Raw purchased files must not be extractable from a public repo.

## Sister sprites

All the sisters come from one layered source file, `assets/characters/sisters.aseprite`. Each animation is a tag: idle, run, jump, fall, attack, hurt, plus the ability poses dash and rising_slash (Gigi), slide and star_throw (Evie: three releases, then the twirl they share), rope_throw and swing (Lucy), and air_slash (Gigi and Lucy), whose blade follows the trail that `SlashArc` draws. `smash` reuses frames from these tags; the `*_frames.tres` files map each Godot animation to its frames. `swing` isn't played on a clock: the game picks its frame from where the rope pulls her (0: point ahead, legs trailing; 1: overhead, knees forward; 2: point behind, arms reaching back), and `hand_offsets` on her `Grapple` says where the rope meets her hand in each. The layers, bottom to top:

| Layer | Used by | What it holds |
|---|---|---|
| `body` | all | Everything the sisters share |
| `base hair` | Evie | The pack's original braid (Gigi and Lucy have their own hair) |
| `sword` | Gigi, Lucy | The blade (Evie throws shuriken instead) |
| `lucy`, `gigi`, `evie` | that sister | Her own hair and other edits (Lucy: short bob) |
| `hush`, `hush back` | Hush, as a sister | Her hair in front of and behind her body, for when she joins the team (so far only in her practice room; the boss has her own file). `silence` (a finger to her lips, eyes closed) is her own pose |
| `evie bangs` | Evie | Exported separately, drawn over her body by a `SpriteOverlay` |
| `slash glow` | sword users | Emissive overlay for the slash |
| `robot glow` | everyone | Emissive overlay: visor across the eyes and a chest core, white in the file and tinted with each sister's signature color in game |
| `cannon arm`, `cannon arm glow` | whoever carries it | The cannon arm gadget on her forearm in every pose, exported separately and drawn over any sister; the glow is tinted with her signature color |

`assets/characters/sprites.toml` lists which layers make up each exported sheet. `sister_base` (body, base hair, sword) is the pack's original look and the default `SpriteFrames`; each sister overrides it with her own sheets via `body_frames`. A fix to a shared layer (say, the `body` run cycle) reaches every sister on the next build.

**Workflow:**
1. Edit `sisters.aseprite` in Aseprite. Toggle layer visibility to preview one sister; visibility does not affect the export.
2. Save, then from the repo root run `python tools/sprites/build_sprites.py` (Python 3.11+, standard library only). It rewrites the PNG strips of every recipe (each `sprites.toml` under `assets/`) whose pixels changed.
3. Commit the `.aseprite` file and the PNGs together.

### Boss sprites

The Magic Cliffs boss (the Guardian) uses the same pipeline: `assets/enemies/guardian_bot/guardian_bot.aseprite` with its own `sprites.toml`. 48×48 frames, facing right, feet on the bottom row. Tags: `idle`, `charge`, `fire` (recoil and muzzle flash, played once per shot), `rise` and `fall` (the leap). Layers:

| Layer | What it holds |
|---|---|
| `body` | The robot itself |
| `stripes` | Shoulder stripes, white in the file; tinted grey, or red once it gets angry |
| `glow` | Visor, chest core and cannon muzzle, white in the file; tinted with its eye color and brightened while a volley charges |

The Sunset Harbor boss (the crane) is in `assets/enemies/harbor_crane/harbor_crane.aseprite`. 48×48 frames holding two parts, each centered in the frame, because the claw drops on its own cable. Tags: `idle`, `warn`, `slam`, `stuck` (also asleep) and `carry`. Layers: `cab` and `claw`, and `cab_glow` and `claw_glow`, white in the file and tinted with its light color. The containers it drops come from the Bay Area tileset.

The Neon City boss (the billboard) is in `assets/enemies/neon_billboard/neon_billboard.aseprite`. 88×56 frames. Layers: `screen` (the hanging panel, exported once, from the `off` tag) and `face` (drawn white, tinted in game to show its mood). Face tags: `idle`, `aim`, `fire`, `wave` and `glitch`. Keep every tag at 3 frames a second or slower: faster flashing can be harmful to look at.

### Small enemy sprites

The patrol, turret, swoop and shield bots work the same way, in `assets/enemies/patrol_bot/`, `assets/enemies/turret_bot/`, `assets/enemies/swoop_bot/` and `assets/enemies/shield_bot/`. 32×32 frames, facing right, feet on the bottom row (the swoop bot flies, so it is centered instead), with two layers: `body`, and `glow` (white in the file, tinted with the bot's eye color). The shield bot has a third, `shield`, because the cannon arm can break it off.

| Bot | Tags |
|---|---|
| Patrol bot | `idle` (shown while it skids from a hit) and `walk` (the planted foot moves 4 px a frame, matching its 30 px/s walk at 7.5 fps) |
| Turret bot | `idle` (the eye scans), `charge` (the vents light up one by one; the game picks the frame from how far the shot has charged) and `fire` (muzzle flash and recoil, played once) |
| Swoop bot | `hover` (rotor spinning), `warn` (eye wide, just before a dive), `dive` (nose down, claws out) and `rest` (eye half shut) |
| Shield bot | `idle` (standing guard), `walk`, `warn` (crouched, eye wide), `shove`, `open` (the shield on the floor) and `turn` (it looks over its shoulder) |

Never edit the exported PNGs by hand; the next build overwrites them. `python -m unittest discover -s tools/sprites` (also run in CI) fails if any PNG no longer matches the source. Keep pixels fully opaque or fully transparent, layers at Normal blend and 100% opacity, and the sprite in RGB color mode; the script stops with an error otherwise.

Hush, the last boss, has `assets/enemies/hush/hush.aseprite` with its own `sprites.toml`: 128×96 frames like the sisters', whose shared body her poses started from. Her mask, its cracks and her eye line are sheets of their own, because the mask cracks at half health and falls off at the end, and the eye takes the color of the style she fights in. Her outline is a shader (`assets/vfx/outline.gdshader`), not art.

## Editing the songs

Each song in `assets/audio/music/` is text that the game turns into sound. To edit one in a music program, take it out as MIDI and bring it back:

```
python tools/song_midi.py export climb
python tools/song_midi.py import midi/climb.mid --check
python tools/song_midi.py import midi/climb.mid
```

`--check` only says what would change. Only changed notes and the speed are written; volumes and the sound of each part stay in the `.tres` file, so tune those in the Inspector. Keep the track names, one note at a time per part, and notes on the 16th grid. An MP3 can't be brought back, only MIDI. MIDI players use their own instruments, so judge the sound in the game.

## Suggested project layout

```
assets/
  characters/{gigi,evie,lucy}/
  enemies/
  tiles/
  backgrounds/    # parallax layers
  vfx/            # particles, shaders
  ui/
  audio/
scenes/
  characters/
  enemies/
  levels/
  projectiles/
  props/          # grapple points and other level pieces
  vfx/
  ui/
scripts/
  characters/
  components/     # reusable child-node components (abilities, Hitbox, Hurtbox, HealthComponent)
  enemies/
  levels/
  projectiles/
  props/
  systems/        # input, swapping, camera, game state
tools/            # Python dev tools (sprite build); ignored by Godot
licenses/
CREDITS.md
```

## Getting started

1. Install Godot 4.7 or newer (stable, standard build, not .NET).
2. Clone the repo and open `project.godot` in Godot.
3. Press F5 to run. The entry scene is `scenes/levels/magic_cliffs.tscn`, a horizontal scrolling stage with parallax layers. `scenes/levels/test_room.tscn` is a single-screen room for testing mechanics (open it and press F6). `scenes/levels/hush_room.tscn` is the same room with Hush as a fourth sister, on stage from the start (on the website, add `?room=hush` to the address): press L or Shift for her silence, which stops small robots, shots and moving ledges within 64 px for 2 seconds (`SilenceAbility`; whatever can be stopped has a `Stoppable` child). `scenes/levels/old_works.tscn` is the start of phase 2, the Old Works, with all four on the team (`?room=works` on the website; no card on stage select yet): a yard, then three rooms only Hush gets through. She stops a `MadLift` low and it carries her up when it wakes, walks under two stopped `Hammer`s, and jumps from the head of a stopped swoop bot, which a `BotHatch` replaces if it is destroyed. Three more rooms need her and a sister: she stops a `SpinningFan` and Evie's star flies between its blades, a `WhippingCrane` and Lucy swings from its hook, a `SlidingGate` of light and Gigi dashes through (`?room=pairs` starts right there). Then come the searchlights, three yards to cross unseen (`SearchlightYard`, `Searchlight`, `LiftingCover`; `?room=lights` starts right there): a quarter of a second in the light and she is back at the yard's start, unhurt. Last comes the Night Watch, the stage's boss (`NightWatch`, `WatchFlare`; `?room=watch` starts at the repair post in front of it): it sees only by its lamp, so let it see you and lead it into a crate. Its tiles, wall and sky are made by `tools/backgrounds/build_old_works.py`.

Prototype controls (keyboard): move **A/D** or **arrows**, jump **Space/K/Z** (hold for a higher jump), attack **J/X** (Gigi and Lucy: sword slash, which plants her feet until it ends or she jumps or uses her ability, and an overhead slash in the air; Gigi, holding **up** (W or the up arrow) on the ground: a rising slash that leaps blade first for double damage, safe on the way up, but open on the way down if she misses; Evie: throws shuriken, up to 3 in flight, straight up while holding **up** and diagonally while holding up and a side), ability **Shift/L** (Gigi: dash, once per jump in the air; it's an attack too, hitting what she dashes through; Evie: slide, low and under gaps; Lucy: hold in mid-air to swing on her rope from a glowing grapple point (it glows brighter and pulses when she can catch it, and until she first grapples a hint at the bottom of the screen names the button), left/right to pump, let go to fly off; Magic Cliffs has five points, starting with a practice one over the safe ground at the start. Lucy's double jump is a second jump press in mid-air, and attacking after it smashes down), gadget **I/C** (uses what the active sister has picked up, e.g. the cannon arm in the Magic Cliffs cave), swap sister **E/O** (next) and **Q/U** (previous), pause **Esc/Enter**; in menus, **W/S** or **up/down** move and jump chooses. Controller (the first one connected works alongside the keyboard, and is picked up when plugged in mid-game): left stick or D-pad move, A jump, X attack, B ability, Y gadget, RB/LB swap, Start pause (Xbox names; the same positions on other pads).

Movement feel is tuned through `@export` values on the `Sister` node (Inspector panel): run speed, jump height, time to apex, coyote time, jump buffer, max shots.

## Desktop builds

Every push and pull request runs the **Desktop builds** workflow, which exports a Windows and a Linux build and uploads them to the run. To play one: open the repo's **Actions** tab, pick the latest **Desktop builds** run, and download **MegaGirlz-windows** or **MegaGirlz-linux** under *Artifacts* (kept for 14 days). Each is a single file with the game inside: unzip and run `MegaGirlz.exe`, or `chmod +x MegaGirlz.x86_64` and run that.

The builds are unsigned, so Windows SmartScreen may warn on first launch ("More info", then "Run anyway").

To export locally, install the 4.7.2 export templates (Editor > Manage Export Templates), then use Project > Export, or from the command line:

```
godot --headless --path . --export-release "Windows Desktop" build/windows/MegaGirlz.exe
godot --headless --path . --export-release "Linux" build/linux/MegaGirlz.x86_64
```

The workflow also runs the whole test suite against the exported game data (the "Test pack" preset), because an export can break things the editor doesn't: Godot's text-to-binary scene conversion silently dropped the menus' options once, so it is turned off in `project.godot`.

## Running tests

Headless tests live in `tests/`. From the project folder:

```
godot --headless --import --path .
godot --headless --path . -s res://tests/run_tests.gd
```

The tests play the game in real time, so one run takes about ten minutes. This runs them all in parallel instead, in about two minutes, and is what GitHub uses (Python 3.11+, standard library only):

```
python tools/run_tests.py --godot path/to/godot
```

The first command imports the project (needed once after cloning or adding files). The runner executes every `test_*` method in `tests/test_*.gd` and exits with code 1 if any test fails. A test fails if a check fails or if Godot reports any error while it runs (a script error, `push_error()`, or an engine error), since a script error ends the test early and would otherwise look like a pass. A test file that does not load also fails. Shared helpers (`TestContext`: checks, rooms, fake keyboard and controller input) are in `tests/support/`. On Windows, `godot` is the `*_console.exe` build.

`project.godot` already sets the pixel-art defaults: 480×270 viewport, `viewport` stretch mode with integer scaling, nearest-neighbor texture filtering, 2D pixel snapping, and HDR 2D on the Forward+ renderer. Change them only in Project Settings, not by hand-editing the file.
