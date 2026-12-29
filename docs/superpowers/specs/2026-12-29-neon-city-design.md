# Neon City, the third stage

Status: approved and built 2026-12-29. Not yet playtested by a person.

## Why

Both stages so far run left to right. A third that climbs as well gives the
game a new shape, not only new scenery. (The reason is our reading of the
request, not something the maintainer has stated.)

## Goals

- A stage about as long as Sunset Harbor, with a tower climb in the middle.
- Rooms stacked on top of each other, usable by any later stage.
- One new thing to stand on: neon signs that switch on and off.

## Not now

- A boss. The stage ends at a door; its boss gets its own design.
- New enemies, ladders, wall jumps, moving platforms.

## What would make it a failure

- A spot only one sister can pass. Special routes are optional rewards.
- Losing a long climb, or health, to one missed jump in the tower.
- Sisters, bots or ledges that are hard to see against the night city.

## Approaches

**Setting**
1. **Neon City (chosen by the maintainer).** ansimuz's Warped City, 16 px
   tiles, public domain by both its web page and its own license file. It
   suits robots and glow, but has few ground tiles, so we draw roof edges.
2. Crystal Caves (ansimuz's Warped Caves). Real cave ground and a ready
   shaft, but a bright pink background, and its own file asks for credit.

**Moving up a room** (our call)
1. **Overlapping screens, switching when she lands (proposed).** The ledge
   between two rooms shows at the top of the lower screen and the bottom of
   the upper one. Going up, the screen scrolls once she stands on it, so a
   jump that falls short never flips the screen back and forth.
2. Ladders, as in Mega Man. Clear, but needs a climbing move and new
   drawings for all three sisters.
3. A camera that scrolls freely upward. Least work, but it breaks the
   fixed-screen style and makes falls harder to judge.

## The stage

| Section | What happens |
|---|---|
| Streets | Safe start, then patrol bots and a turret on solid ground |
| Tower | Three screens straight up; checkpoint at the foot and on the roof |
| Skyline | Gaps between rooftops, turrets and swoop bots, a checkpoint halfway |
| Door | Walking in shows Stage clear |

```
                      roof > gap > roof > gap > DOOR
             [screen 3]
             [screen 2]
 streets >>> [screen 1]
```

- **Falling in the tower costs height, not health.** She lands on a ledge
  below or in the room under it. Only the skyline has pits: 1 health and
  back to the checkpoint, as in the other stages.
- **Every required jump** is within the jump all three sisters share.
- **An optional heart for each sister:** a high one past a bot for Gigi's
  rising slash, one behind a turret best hit at an angle by Evie, and a long
  swing for Lucy.
- Swoop bots are not placed over required gaps, or in the tower.

## Neon sign platforms

- Lit: solid, and can be jumped up through. Dark: she falls through.
- About 2 seconds lit and 1.2 dark, so there is time to look and jump.
- A sign flickers for its last half second. It flickers at most 3 times a
  second, because faster flashing can be harmful.
- They are always over something safe to land on, never over a pit.
- Lit and dark differ in brightness and outline, not only in color.

## Rooms and falling

- `CameraRoom` gains a top and bottom, for its area and for the camera.
  Their defaults keep Magic Cliffs and Sunset Harbor exactly as they are.
- `RoomCamera` scrolls up and down the way it now scrolls sideways. Going
  down switches as she crosses; going up switches when she lands.
- A respawn is a teleport in any direction, so it cuts instead of scrolling.
- Each stage has one fixed height below which she has fallen out. The
  skyline is far above the streets, so here it is measured from the bottom
  of the current room.

## Look and sound

- Layers, far to near: night sky with a red horizon, skyline, buildings,
  then the rooftops she runs on. Buildings are darkened if anything on
  stage gets lost against them.
- Glow on signs and windows, kept dimmer than the sisters and attacks.
- The pack's signs carry invented or joke brand names. Use the plain ones
  and leave out any that resemble a real brand.
- We use the pack's art only, not its music, which has its own terms.
- Original song, written as a `ChiptuneSong` like the others.
- Credit in `CREDITS.md`, license text in `licenses/warped-city/`.

## Order of work, one pull request each

1. **Stacked rooms**, tested in a small test level. No visible change.
2. **The city's look** and the streets, ending at the door, on stage select.
3. **The tower**, with the neon signs.
4. **The skyline**, its enemies, hearts and checkpoints.
5. **Song and polish.**

A playtest of the first two stages is most useful before step 4, which sets
the difficulty.

## How we know it works

- Tests: scrolling up and down, a jump that falls short, a respawn from
  another room, and pausing during a scroll; signs hold her when lit, drop
  her when dark and flicker first; every required jump is in reach; a fall
  in the tower costs no health and in the skyline costs 1.
- Pictures of each section with every sister and bot, to check they stand
  out.
- The existing suite stays green, in source and exported form.
- A person plays it: tests can't judge difficulty or fun.

## Left to the builder

Exact platform positions, enemy counts, section lengths, sign timings within
reason, the stage picture, and the names of scripts not given here.
