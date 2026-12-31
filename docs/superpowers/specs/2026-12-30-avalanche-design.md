# The avalanche: a race down through the Magic Cliffs cave

Status: approved; step 1 (the shaft) is built. The maintainer's idea: "the cave should have an
avalanche, where instead of climbing they have to navigate going down under a
time pressure scene". Everything else here is a proposal.

## Why

The cave is flat and can be taken at any pace. A chase turns its end into the
stage's big moment, and going down feels different from the climb in The
Heart: she can move fast, but she can't see far ahead.

## Goals

- A rush of about 25 to 30 seconds, four screens deep.
- ~~Any sister can do it alone.~~ Changed by the maintainer: it takes all three
  sisters' abilities (see "As built, step 2" and "step 3").
- Each sister's own move saves a little time somewhere.
- Being caught always feels fair: she could see or hear it coming.

## Not now

- A song of its own. The stage's music goes on, under the rumble.
- Robots in the shaft. The rock is the enemy.
- Changes to the climb in The Heart.

## What would make it a failure

- Drops onto something harmful she could not have seen.
- Standing still because the screen is slower than she is.
- Losing a lot of progress for one mistake, right before a boss.

## Approaches: what the screen does

1. **The screen follows her down, and the rock comes after her (chosen).** She
   can get ahead, and falling fast is a reward. The rock is a thing in the
   world, not the edge of the screen.
2. The climb upside down: the screen moves by itself. Most of the code exists,
   but she falls at up to 420 px a second and would drop off the bottom of the
   screen at every ledge. She'd have to be held back, the opposite of a rush.
3. The rock is always just behind her, however fast she is. Always tense, but
   playing well makes no difference.

The chosen way borrows a little from the third: the rock is never more than
half a screen behind, so the pressure doesn't go away.

## What the player meets

```
 hall ->  ____________  floor shakes, then gives way
         |   #    #   |  <- rock coming down
         |=======    =|  1. plain ledges, gap right, gap left
         |=    =======|
         |====%%%%====|  2. cracked floor: gives way under her
         |   o        |  3. boulders, announced by dust
         |====    [X]=|  4. rubble: one hit from anyone
         |____________|_-> way out, cracked rock and heart, boss
```

1. **The start.** Past the turret stands a checkpoint. She walks onto a floor
   one screen wide, and the way back closes. The ground rumbles for 1.5 s, dust
   falls, RUN! shows, and the floor gives way. She lands on the ledge below.
2. **Ledges.** Each reaches almost across, with its gap on changing sides, so
   she runs and drops. They are 80 to 112 px apart, so the next one is always
   on screen before she drops.
3. **Cracked floor.** It shakes for 0.4 s once she stands on it, then falls.
   Waiting is safe but costs time.
4. **Boulders.** Dust trickles for 0.7 s where one will fall. It costs 1 health
   and shatters on the next ledge.
5. **Rubble.** A loose heap in the way. One hit of any kind clears it.
6. **The bottom.** She runs out to the right, the rock slams down behind her
   and seals the shaft, and it is quiet. Then come the wall of cracked rock
   with its heart, the way out and the boss, as today.

**Each sister's moment:** Gigi's dash clears rubble without stopping. Evie's
slide goes under a low shelf the others must go around. Lucy's smash breaks
cracked floor at once.

## The rules

- The rock comes down at a steady speed. It is set so that a clean run by a
  practiced player has about a third more time than it needs, measured with
  each sister, and it is one number to change.
- More than half a screen behind her, it catches up to that distance.
- Touching it costs 1 health and puts her back at the checkpoint at the top.
  The shaft starts over with everything in place. The team being knocked out
  does the same, with full health, as anywhere.
- The screen only ever moves down.
- While the rock is off screen, pebbles fall from the top edge and the rumble
  grows as it comes closer. There is no countdown number: the rock shows it.
- Pausing stops everything. A gadget works as usual, and a cannon shot clears
  rubble. The cannon itself stays up in the cave: no one can go back for it.

## What it takes

- The way out, the bridge and the boss move to the bottom of the shaft: about
  1,100 px down and one screen to the right. This touches the most.
- The sky and sea stay with the screen's height, as they do in The Heart, so
  the bridge looks the same down there. Above, nothing changes.
- The rooms from the shaft on get their own height, which the camera rooms can
  do already. Falling out of the stage is then judged by the room, not by one
  fixed height, also as in The Heart.
- New pieces: the avalanche itself (rock, camera, start, end), cracked floor
  that gives way, boulders, and rubble. The climb's way of making its obstacles
  anew for each try is used again.
- Rock is drawn from the cave tiles, with dust from the particles there are.
- New sounds: rumble, crumbling floor, boulder, the final slam.
- The screen shakes lightly during the run, harder only at the start and end.
  Nothing flashes more than 3 times a second.

## Tests

- Whoever starts, the team gets down with real button presses, unhurt, with time
  to spare; the spare time is printed so the speed can be judged.
- Standing still gets her caught, costs 1 health and starts it all over.
- No jump, double jump, dash or slide crosses a cave-in, and one swing does not
  cross the longer two.
- Getting ahead never leaves the rock more than half a screen behind.
- Swapping, pausing and being knocked out on the way down leave nothing broken.
- The boss, his room and the stage's ending work where they are now.

## Order of work, one pull request each

1. **The shaft:** the move to the bottom, the falling rock, the start and end,
   and plain ledges. Playable from end to end.
2. **The dangers:** cracked floor, boulders, rubble, each sister's shortcut,
   sounds, and the final speed.

As built, step 1: the way out moved 1,024 px down and 752 px to the right. A
clean run takes about 29 s. The rock comes at 30 px a second and is never more
than 140 px above her, so it shows at the top of the screen near the end of
each ledge. Standing still for about 4 seconds gets her caught.

As built, step 2: the maintainer asked for a varied route instead of running
back and forth, with cave-ins that need Lucy's rope and several swings where
possible. From the top:

- a plain ledge, then **broken ledges** to hop across; falling between them
  lands on a lane blocked by rubble, under a boulder
- the **first cave-in**: one swing
- the **second**: two swings
- the **third**: two or three swings, past three points
- the **final drop**: two cracked floors with boulders, then a sprint, over a
  low shelf or (Evie) under it with a slide

The far sides of the two longer holes are about level with the near ones. Lower
down, a single swing carries her across (measured), as she has longer to fly.
A fall into a hole costs 1 health and puts her back on its ledge, and the rock
backs off to 180 px. The post in front of the shaft is a repair post, so when
Lucy is knocked out, being caught once brings her back: nobody gets stuck.

The way out moved another 352 px down. The rock comes at 20 px a second and is
never more than 200 px above her. A clean run takes about 22 s. After the second
and third holes she drops further than the screen shows; both drops end on
plain floor.

As built, step 3: the maintainer asked for places that need Gigi and Evie too.
In order: Evie slides under a slab in the lane below the broken ledges, Lucy
swings over the first cave-in, Gigi dashes through a wall on its far side, Lucy
crosses the two longer cave-ins, Gigi dashes through a second wall and Evie
slides under a second slab. Each is marked with the sister's name, symbol and
color. When any sister is knocked out, being caught once brings her back at the
post, as for Lucy.

As the post is a repair post, it also mends the 1 health that being caught
costs: what she loses is the way down, not health.

The maintainer's playtest then decides the speed. That is the one thing tests
can't judge.
