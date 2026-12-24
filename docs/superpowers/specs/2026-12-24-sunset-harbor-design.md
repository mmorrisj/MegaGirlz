# Stage select and Sunset Harbor

Status: approved 2026-12-24. Being built in the order below.

## Why

The game has one stage. A second one, and a screen to choose between them,
makes it feel like a full game rather than a demo. (The reason is our
reading of the request, not something the maintainer has stated.)

## Goals

- A stage select screen between the title and the stages.
- Sunset Harbor: a stage about 1.5 times as long as Magic Cliffs before its
  boss door, using the enemies, checkpoints, hearts, grapple points and
  camera rooms that already exist.
- Magic Cliffs teaches the moves; the harbor tests them.

## Not now

- A harbor boss. The stage ends at a door; the boss is its own design later.
- Saving progress to disk, unlocking stages, new enemies, vertical rooms.

## What would make it a failure

- A spot only one sister can pass. Special routes are optional rewards.
- Enemies or platforms that are hard to see against the sunset.

## Approaches

**Art**
1. **Bay Area set, already in the repo (chosen by the maintainer).** CC0,
   ready now, robots suit it. It is small and flatter than Magic Cliffs.
2. A new free pack. Might match Magic Cliffs better, but needs choosing, a
   license check and probably a separate background.

**How the game knows its stages** (our call)
1. **A `StageInfo` resource per stage, listed on `Main` (chosen).** Holds an
   id, title, picture and scene. Adding a stage means adding one file to a
   list, with no code change.
2. Scene paths written into the stage select script. Less to set up, but
   every new stage means editing code.
3. A global stage-manager autoload. `Main` already swaps screens, so it
   would duplicate that.

## Stage select

```
          SELECT STAGE

   [ picture ]    [ picture ]
  MAGIC CLIFFS   SUNSET HARBOR
     CLEAR
```

- START on the title opens it. Left and right choose, jump starts the
  stage, pause goes back to the title.
- Every stage is open from the start. Finishing one returns here (it used
  to return to the title) and marks it CLEAR until the game is closed.
- `Main` remembers which stage is running, so RESTART STAGE restarts that
  one. The pause menu gains no new options.
- It uses the per-player input layer, not Godot's `ui_*` actions.

## Sunset Harbor

| Section | What happens |
|---|---|
| Dock | Safe start, then patrol bots and one swoop bot over solid ground |
| Crane yard | Gaps over water, stepping across tanks; checkpoint at each end |
| Rooftops | Turrets and swoop bots together, on platforms of mixed height |
| Door | Walking in shows Stage clear |

- **A moment for each sister, all optional:** a high bot guarding a heart
  for Gigi's rising slash, a turret best hit at an angle by Evie, and a long
  swing over the water to a heart for Lucy.
- Every required gap can be crossed with the jump all three sisters share.
- Falling in the water costs 1 health and returns you to the checkpoint, as
  pits do now.
- Swoop bots are not placed over the required water jumps.

## Look

- 16 px tiles from `assets/tiles/bay_area`. The background picture is split
  into sky, cloud and water layers that scroll at different speeds.
- A foreground strip of water runs between the piers.
- The maroon swoop bot is hard to see on the pink sky. Fix that in the
  scene (for example by darkening the upper sky) before changing the bot.
- Any new art goes through a source file and the build script.
- Original song, written as a `ChiptuneSong` like the others.

## Order of work, one pull request each

1. **Stage select** with Magic Cliffs as its only entry.
2. **The harbor's look** and a short playable dock ending at the door.
3. **The full stage:** crane yard, rooftops, enemies, checkpoints, hearts.
4. **Song and polish.**

## How we know it works

- Tests: choosing, starting, restarting, clearing and backing out of the
  stage select; every placed enemy and checkpoint sits where it should; the
  water returns her to the checkpoint; the door finishes the stage.
- A test that every required gap is within the shared jump's reach.
- The existing suite stays green, in source and exported form.
- A person plays it: tests can't judge difficulty or fun.

## Left to the builder

Exact platform positions, enemy counts, section lengths, the stage pictures,
and the names of scripts not given here.
