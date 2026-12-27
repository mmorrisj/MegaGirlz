# The harbor crane: Sunset Harbor's boss

Date: 2026-12-27. Status: approved in conversation ("Complete all").

## Why

Sunset Harbor ends at a door with no fight. It should end like Magic Cliffs
does, with a boss, and that boss should give the newer moves (Gigi's rising
slash, Evie's angled throws, Lucy's rope) something to do. The Guardian
fights on the ground, so this one fights from above.

## Goals and non-goals

- A crane robot on a rail over one fixed screen, before the stage's door.
- Readable: every attack shows where it will land before it does.
- Each sister has a weakness to use, but none is required.
- Not in this change: saving, a new song, falling in water during the fight.

## Approaches

1. **Crane on a rail (chosen).** Fits the crane yard and the newer moves.
   Most moving parts.
2. **Diving submarine.** Uses the water, but the player waits for it.
3. **Dock loader.** Simplest, but plays like the Guardian.

For the code, the arena only accepted `GuardianBot`. A thin `Boss` base class
holds what an arena needs (start, reset, health, defeat) and the shared
reaction to weakness hits. Copying the arena would duplicate the gates, bar
and team-wipe logic; duck typing would lose static typing.

## The fight

| Step | What happens |
|---|---|
| Follow | The cab follows the active sister along the rail |
| Slam | It stops, its light brightens, then the claw drops straight down |
| Stuck | The claw is caught in the deck: the main chance to hit back |
| Fetch | It drives off the far side and returns with a container |
| Drop | A shadow on the deck shows where the container would land; above her it stops, then lets go |

Slams and containers alternate. Below half health, warnings are shorter and
it brings two containers in a row.

| Sister | Weakness | Effect |
|---|---|---|
| Gigi | Rising slash while the claw is stuck | Triple damage |
| Lucy | Smash while the claw is stuck | Triple damage |
| Evie | A star while it carries a container | Double damage, and it drops early |

A triple-damage hit shakes the claw loose, so each opening allows one. The
cab and the claw are one target with one health bar: a swing that touches
both counts once. Only the falling claw and falling containers hurt.

## The arena

One 480 px screen after the pier's checkpoint: solid deck, two grapple
points under the rail, a gate at each side. The door stands beyond the right
gate, so Stage clear still comes from the door. A team wipe resets the crane.

## Order of work, one commit each

1. `Boss` base class; `BossArena` accepts any boss, with an optional banner.
2. The crane's art (Aseprite source and recipe) and sounds.
3. The crane, its container, and the arena at the end of the stage.
