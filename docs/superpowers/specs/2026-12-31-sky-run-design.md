# The sky run: Neon City's timed part

Status: approved and built. The maintainer's idea: "the time pressure components of the
game are the most compelling, and think every stage should have some sort of
obstacle, one that has you working in the sky and cant fall while the screen
pans left to right". Everything else here is a proposal.

## Why

Magic Cliffs has the avalanche (down) and The Heart the rising dark (up).
Neon City ends in quiet rooftops before its boss. A run through the flying
traffic, with nothing below, gives it a big moment of its own.

## Goals

- About 45 seconds, in two legs with a rest between them.
- The screen moves by itself, left to right, over open sky.
- Every leg needs all three sisters, each at a place marked as hers.
- A miss always feels fair: she could see it coming.

## Not now

- Hush. She isn't in the first four stages.
- A song of its own, or enemies that shoot during the run.
- The timed parts of the other stages (see the end).

## What would make it a failure

- An invisible wall at the right edge that drops her into a gap.
- A platform that vanishes under her, or a landing she can't see.
- One slip near the end costing the whole 45 seconds.
- A stage that has become too long.

## Approaches: what the screen does

1. **It moves at a steady pace, and faster while she is ahead (proposed).** It
   never waits. When she is two thirds of the way across, it keeps up with her.
   Being fast earns about 5 seconds of room, and nothing ever stops her in
   mid-air.
2. One fixed speed. Simplest, but she runs at 140 px a second and the screen at
   about 60, so she would keep hitting the right edge and have to wait.
3. She rides one convoy while the city rushes past. Looks fast, but she could
   stand still, so there is no time pressure.

## Approaches: where it goes

1. **In place of the second half of the skyline (proposed).** The stage gets
   about five and a half screens longer (four was my first guess). The rooftops after the halfway checkpoint, with a
   swoop bot, a patrol bot, a turret and Lucy's heart, make way for it. Lucy's
   heart moves into the run.
2. Between the skyline and the boss. Nothing is lost, but the stage gets about
   seven screens longer, and its last stretch would drag.
3. A stage of its own. More work, and Neon City stays without a timed part.

## What the player meets

```
 roof        leg 1, 20 s             barge            leg 2, 20 s        roof
[post]~ truck  truck  crane  truck ~[ post ]~ drones  sign  cranes truck ~[boss]
        hop    slide  swing  dash     rest     hop    star  2 swings dash
               Evie   Lucy   Gigi                     Evie  Lucy   Gigi
----------------------------- nothing below --------------------------------
```

1. **The start.** A repair post on the last roof. The roof's far edge has a
   boarding ramp and the sign RUN! She steps onto the first truck, the way back
   closes, and after 1.5 s the screen moves.
2. **Leg 1, each move once.** Hops across trucks and a police car; a low
   billboard on a truck that only Evie's slide gets under; a gap only Lucy's
   rope crosses, from a crane; a barrier across a truck that only Gigi's dash
   gets through.
3. **The barge.** A wide cargo ship. The screen stops, a repair post stands
   here, and she can take a breath.
4. **Leg 2, the same moves, combined.** Small drones that bob up and down; a
   switch Evie hits with a star thrown upward, which lights a row of signs to
   cross; two swings in a row for Lucy; a dash for Gigi that ends on the
   last truck.
5. **The far roof.** The screen stops, it is calm again, and the checkpoint and
   the boss follow as today.

An optional heart in each leg lies on a higher, riskier way: Lucy's in leg 1,
one anyone can reach in leg 2.

## The rules

- **Speed:** 60 px a second to start with. One number to change.
- **Falling or being left behind** costs 1 health and puts her back at the
  last repair post. That leg starts over with everything in place. The post
  mends the health, so what a miss really costs is at most 20 seconds.
- **Left behind** means she is completely off the left edge. That edge glows
  red once she is within 48 px of it, brighter as it gets closer.
- **No one gets stuck.** The post brings back a knocked-out sister, as in the
  avalanche.
- **Places that need a sister** carry her name, symbol and color, and are on
  screen at least 3 seconds before she must pass them.
- **Every hop** is within the jump all three share, with room to spare. Moving
  things are judged at their worst moment.
- **Signs over the pit stay lit once switched on.** The stage's flickering
  signs are never placed over a pit; that rule stays.
- **Nothing shoots.** The sky and the clock are the challenge.
- Pausing stops everything. Gadgets work as usual.

## Look and sound

- The Warped City pack we already use has a cargo truck, a police car, two
  bikes and a drone, public domain like the rest. The truck, car and drone can
  be stood on. The bikes have riders, so they only pass by in the background.
- Their tops are uneven, so each gets a flat, glowing deck. What glows on top
  can be stood on; nothing in the background does.
- The writing on them is painted out. They are turned to fly to the right.
- Trucks sway by a few pixels and have lit engines. The buildings behind move
  faster than usual, so it feels quick.
- New sounds: engines passing and the edge warning. The stage's song goes on.

## What it takes

- A new piece, `SkyRun`, that moves a `CameraRoom` sideways the way `RisingDark`
  moves one up. It never touches the camera; `RoomCamera` does.
- `RoomCamera` already follows a room that moves, so far only up and down.
- `SlidingLedge`, the grapple point, star switch, energy barrier, repair post and
  sister marks are used again. New: the vehicles, the low billboard, and signs
  that a switch turns on for good.
- The arena, boss and door move to the right. Tests that name their places
  change with them.
- Obstacles are made anew for each try, as in the other two timed parts.

## Tests

- The team gets through each leg with real button presses, unhurt, with
  time to spare; the spare time is printed so the speed can be judged.
- Standing still, and falling, cost 1 health and restart only that leg.
- Without the right sister, none of the marked places can be passed.
- Running ahead never puts her off the screen.
- Swapping, pausing and a knocked-out team leave nothing broken.
- The first half of the skyline, the boss and the door work as they do now.

## Order of work, one pull request each

1. **The run itself:** vehicles, the moving screen, both legs with plain hops,
   the barge, falling and restarting. Playable from end to end.
2. **The sisters' places:** slide, swings, dashes, the switch, the hearts, sounds,
   and the final speed.

A playtest between the two decides the speed: tests can't judge a rush.

As built, step 1: with plain hops only, 60 px a second left far too much time,
so the screen moves at 90. A clean run takes about 9 s a leg and the screen
about 14. The sisters' places will take time, so step 2 sets the speed again.
A full jump lands on the next drone, not past it: they are narrow, so they
stand about 60 px apart. Lucy's old heart is gone until step 2 brings it back.
The bikes, the faster buildings and the new sounds come in step 2 as well.

As built, step 2: the speed stayed at 90. A run without a mistake takes about 9 s
a leg, the screen about 14, so a player has some 5 s to think and swap. Leg 2 has
two drones and a truck fewer than in step 1; the signs and the second gap took
their place. The switch is big enough to hit from anywhere on the car, straight up
or at an angle. The swings work wherever she lets go past a crane, and her second
jump is spare. Lucy's heart needs that jump; the one in leg 2 is a full jump high.

## Left to the builder

Exact places, the vehicles' sway, the look of the billboard and the ramp, and
names of scripts not given here.

## Timed parts for the other stages (ideas only)

One per stage, each with a pressure of its own. Each gets its own design.

| Stage | Idea |
|---|---|
| Sunset Harbor | Cargo belt: the floor drags her back toward a crusher (designed in 2026-12-31-cargo-belt-design.md) |
| First search | Searchlights: silence them and cross before they wake |
| Second search | Collapsing bridge: each part needs another sister |
| Where Dr. Vale is kept | Lockdown: doors closing ahead of her |
| Dirge's own place | Escape: a bit of everything |
