# CLAUDE.md

Context and working rules for AI coding assistants on this repo. See README.md for the full concept and roadmap.

## Project summary

Side-scrolling, single-player 2D action platformer (Mega Man style) in **Godot 4 / GDScript**. The player controls a team of three robotic sisters (Gigi, Evie, Lucy), each with a unique ability (abilities TBD), and swaps between them instantly; the `Party` node owns the roster and the swap. Local co-op is deferred, not ruled out. Art style is modern pixel art (detailed sprites plus HDR glow, 2D lights, particles), prototyped with free/CC0 packs.

## How to work in this repo

- **Small, incremental changes.** One feature or fix per change. Propose the next step rather than implementing several milestones at once.
- **Follow the roadmap order** in README.md unless asked otherwise.
- **Give honest feedback.** If a requested approach conflicts with Godot best practices or will cause pain later (especially with multiplayer input or swapping), say so and suggest the alternative.
- Explain Godot-specific concepts briefly when introducing them. The maintainer is an experienced Python developer who is new to Godot.

## Godot conventions

- Godot 4.x APIs only (e.g. `CharacterBody2D`, `TileMapLayer`, `AnimatedSprite2D`, `Parallax2D`). No Godot 3 patterns (`KinematicBody2D`, `move_and_slide` with arguments, `TileMap` for new work).
- **Static typing in GDScript everywhere**: `var speed: float = 120.0`, typed function signatures.
- Style: follow the official GDScript style guide. snake_case for files, functions, and variables; PascalCase for `class_name` and nodes.
- **Composition over inheritance.** Prefer reusable child-node components (e.g. `HealthComponent`, `AbilityComponent`) over deep class hierarchies.
- Use **signals** for decoupled communication. Avoid `get_node` paths reaching up or across the tree.
- Use autoloads sparingly, only for true global systems (e.g. `PlayerManager` for device-to-player assignment).
- Hush's silence stops whatever has a `Stoppable` child: give one to every new small robot, enemy shot and moving ledge, never to a boss.
- Use `@export` for tunable values so they can be adjusted in the editor.
- Keep scenes and scripts paired by name: `scenes/enemies/patrol_bot.tscn` ↔ `scripts/enemies/patrol_bot.gd`.
- Each sister is her own scene inheriting `scenes/characters/sister.tscn` (`gigi.tscn`, `evie.tscn`, `lucy.tscn`, and `hush.tscn`, so far only in `hush_room.tscn` and `old_works.tscn`): it sets her colors, look, weapon and abilities. They share `sister.gd`; give a sister her own script only for behavior the others don't have. Levels place these scenes and set only their position.

## Input (keep co-op possible)

The game is single player for now, but keep the input layer co-op ready so local co-op can be added later without a rewrite.

- Each player slot is bound to specific input devices (keyboard and/or controller IDs); today only slot 0 exists, on the keyboard plus the first connected controller (`PlayerManager.bind_player_one`).
- **Do not rely on default global input actions** (`ui_left`, etc.) for gameplay. They merge all devices. Use a per-player input layer that filters `InputEvent.device`, or generate per-player actions (e.g. `p1_move_left`).
- Character control must be **decoupled from player identity**: a sister is controlled by whichever player slot is assigned to her. Swapping changes the assignment, never the character scene.
- Drop-in/drop-out (a controller connecting or disconnecting mid-game) arrives with co-op.

## Camera

- Single `Camera2D`, Mega Man style: fixed-screen rooms and horizontal scrolling sections (`CameraFollow` keeps the active sister centered, in whole pixels, within the camera limits). No free zoom (non-integer zoom makes pixel art shimmer). No split-screen.
- Rooms: a level's `RoomCamera` owns the camera limits through its `CameraRoom` children (each an x range plus the limits to use there; turn on `stacked` for rooms on top of each other). Crossing into another room freezes the game and scrolls (upward, once she lands); a teleport cuts. Don't set camera limits from gameplay code; for a screen that moves by itself, turn on the room's `moves` and move the room (see `RisingDark`, which climbs, `Avalanche`, which follows her down, and `SkyRun`, which moves right).
- Backgrounds are layered `Parallax2D` nodes; farther layers get a smaller `scroll_scale`.
- If co-op is added, players who fall behind are handled by a catch-up rule (teleport or bubble respawn), not by zooming out.

## Visuals and game feel

- Internal resolution 480×270, integer-scaled. Characters about 40–48 px tall. One tile size across all packs.
- Renderer is Forward+ with HDR 2D enabled. Glow comes from `WorldEnvironment` plus `modulate` values above 1.0; keep the glow threshold high.
- Game-feel effects (hit-stop, screen shake, hit flash, particles) are core features. Build them as reusable components or signal listeners, not ad hoc code in character scripts.
- Each sister's signature color drives her palette and an emissive element, so the player always knows who is on stage.

## Assets

- Never commit purchased assets to a public repo. The repo should stay private while it contains them.
- When adding a pack, also add `licenses/<pack-name>/` and an entry in `CREDITS.md`.
- Pixel art: nearest-neighbor filtering, integer scaling.
- Sister sprites have one source: `assets/characters/sisters.aseprite` (shared and per-sister layers) plus the recipe `assets/characters/sprites.toml`. The boss works the same way (`assets/enemies/guardian_bot/guardian_bot.aseprite` and its `sprites.toml`). `python tools/sprites/build_sprites.py` rebuilds the PNG strips for every `sprites.toml` under `assets/`; never edit or generate the exported PNGs directly.
- "Free" does not mean CC0. Verify each pack's license before committing it.

## Out of scope (unless explicitly requested)

- Online/networked multiplayer
- Split-screen
- 3D
- Web export as a primary target (Compatibility renderer lacks HDR 2D glow)
