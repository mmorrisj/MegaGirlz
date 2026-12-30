# The living billboard: Neon City's boss

Date: 2026-12-30. Status: approved.

## Why

Neon City gives up its piece of the Heart at a door, with no fight. The
Guardian fights on the ground and the harbor crane from above; this boss
should use the city's own idea, signs that switch on and off, and show that
Hush has taken the city over.

## Goals and non-goals

- One face, three hanging screens, on one fixed rooftop screen before the door.
- Readable: every attack shows where it will hit before it does.
- Any sister can win alone, from the roof. Weaknesses are a bonus.
- Not now: a new song, the ending, Hush in person, falling during the fight.

## What would make it a failure

- Flashing. Nothing blinks more than 3 times a second (as in `NeonSign`).
- Waiting around: a hit must be possible at least once every turn.
- A face or beam that is hard to see against the night city.

## Approaches

1. **Living billboard (chosen by the maintainer).** Fits the stage and the
   story, and needs little art. Its personality has to come from its face.
2. Masked duelist. The most Mega Man-like, but needs a full set of character
   drawings, and spends the idea best saved for Hush.
3. Patrol airship. Simplest, but plays like the crane.

For the code (our call): one `Boss` that owns three `BillboardScreen` nodes,
of which only the lit one can be hit. Three separate bosses sharing health
would need changes to `BossArena`; this needs none.

## The fight

| Step | What happens |
|---|---|
| Appear | The face lights up on the screen nearest the active sister, never the same one twice running |
| Aim | A thin beam follows her, then locks in place |
| Bolt | A bolt strikes along the locked beam |
| Wave | It moves to another screen; that screen brightens, then a wave of light runs along the roof both ways. Jump it, or stand on a lit sign |
| Glitch | The face scrambles and its screen drops low, within a sword's reach from the roof: the main chance to hit back |

Then it starts again. Below half health the warnings are shorter and it
fires two bolts, from two screens, before the wave.

| Sister | Weakness | Effect |
|---|---|---|
| Gigi | Rising slash up into the screen while it aims, from a sign or the roof | Triple damage, and no bolt |
| Evie | A star, thrown up or diagonally, while it aims | Double damage, and no bolt |
| Lucy | Smash onto the dropped screen | Triple damage, and it goes back up |

The air slash suggested earlier can't be Gigi's weakness, because Lucy has
it too. It does normal damage. Touching a screen never hurts; only the bolt
and the wave do, 1 health each.

Starting values, all `@export`: aim 1.0 s, locked 0.5 s (0.35 when angry),
glitch 2.2 s, wave 150 px/s (0.8 s of warning, 0.55 when angry), health 24 (the crane has 18; at 18 a scripted fight using every weakness took 15 seconds).

## The arena

One 480 px screen added after the present roof, with solid floor throughout:
a gate at each side, three 80x48 screens hanging 100 px above the roof, and
two neon signs between them, 56 px up (a full jump is 72), lit in turn. A
new `CameraRoom` holds the camera. A checkpoint stands just outside. The door
moves beyond the right gate, so Stage clear still comes from the door. A team
wipe resets the boss.

## Order of work

One commit each, in one pull request:

1. The face and screen art (Aseprite source and recipe) and sounds.
2. The boss, its bolt and wave, with tests in a bare room.
3. The arena at the end of Neon City, and the stage's tests.

Tests cover: the beam locks before the bolt and the locked spot is the one
hit; a wave can be jumped and a lit sign avoids it; every sister can hurt it
from the roof; each weakness, and that it does nothing at other times; a
team wipe resets it; the door can't be reached before it is beaten.
