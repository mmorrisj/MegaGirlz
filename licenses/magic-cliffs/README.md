# Magic Cliffs asset pack

- **Author:** Luis Zuno (ansimuz)
- **Source:** ansimuz.itch.io (Magic Cliffs Environment, Godot edition), downloaded October 2026
- **License:** personal and commercial use, modification, and redistribution allowed; credit not required but appreciated. See `public-license.txt` (copied unchanged from the pack).

Files used from the pack (renamed to snake_case where needed):

| Pack path | Repo path |
|---|---|
| `World/tileset.png` | `assets/tiles/magic_cliffs/tileset.png` |
| `World/world-tileset.tres` | `assets/tiles/magic_cliffs/magic_cliffs_tileset.tres` (texture path updated) |
| `World/sky.png`, `clouds.png`, `sea.png`, `far-grounds.png` | `assets/backgrounds/magic_cliffs/` |
| (derived from `World/tileset.png`) | `assets/tiles/magic_cliffs/cave.png`: cave floor, walls and ceiling, made by `tools/backgrounds/build_cave.py` |
| (drawn in the same colors, not from the pack) | `assets/tiles/magic_cliffs/boulders.png`: the loose rock of the avalanche, made by the same script |
| `Player/spritesheets/*.png` | `assets/characters/sister_base/` (recolored per sister by a shader) |
| (built from the sheets above) | `assets/characters/sisters.aseprite`: all frames with one tag per animation, split into shared and per-sister layers (see the README's *Sister sprites*) |
| `Enemies/ShurikenDude/Shuriken/shuriken.png` | `assets/projectiles/shuriken.png` (Evie's thrown star) |
| (derived from the sheets above) | `assets/characters/evie/bangs/`: Evie's bangs overlay, built from the `evie bangs` layer of `sisters.aseprite` |
| `World/world.tscn` (tile layout only) | `scenes/levels/magic_cliffs.tscn` (converted to `TileMapLayer` and `Parallax2D`) |

Not in the repo yet: enemies (fox, shuriken thrower) and music.
