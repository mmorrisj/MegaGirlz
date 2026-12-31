# The cargo belt: Sunset Harbor's timed part

Status: approved 2026-12-31. Both steps are built; a playtest of the speeds is still to come. The maintainer asked for a timed obstacle in every stage and
liked the time pressure most of all. The cargo belt was one idea on the sky
run's list. Everything else here is a proposal.

## Why

Sunset Harbor goes from its rooftops to the boss without a big moment. It is
a harbor, so its danger is cargo: a hall that sorts and crushes it, with floors
that never stand still.

## Goals

- About 40 seconds, in four rooms of one screen each.
- The floor drags her toward a press. Standing still is never safe.
- Each room teaches or mixes one idea, and shows all of it at once.
- Every sister is needed, each at a place marked as hers.
- It feels different from the sky run, the avalanche and the rising dark.

## Not now

- New enemies in the hall, and Hush.
- A song of its own.

## What would make it a failure

- It plays like the sky run with other pictures.
- Hopping along beats the belt.
- She is squeezed between cargo and a wall with no way out.
- She can't tell which way a belt runs before she steps on it.

## Approaches: where the pressure comes from

1. **Four still screens, each with a press in sight (proposed).** The screen
   doesn't move; the floor does. The press waits at the end of the belt, a few
   steps behind her. Belts can be turned round. A miss costs one room, about
   ten seconds.
2. One long belt with cargo riding toward her. It sounds right, but if
   everything rides the belt, it is the sky run again: only the picture differs.
3. One long belt, with things that stand still beside it. Different enough, but
   the press is soon off the screen, and the pressure goes with it. A press that
   follows her would be the avalanche again.

## Approaches: where it goes

1. **Between the rooftops and the pier (proposed).** Nothing is lost. The pier,
   the boss and the door move right by four screens. The way to the boss is
   about four and a half screens long now, so it almost doubles.
2. In place of the rooftops. The stage keeps its length, but loses its turret,
   its high bot for Gigi and three hearts.

## The rooms

She comes in over the press, on a ledge, and drops onto the belt beyond it.
`<` runs back to the press, `>` runs ahead.

```
1. Anyone                          2. Evie, then Gigi
 in                                 in
 __|          []       [] ____      __|     |gate|      :      ____
 PRESS <<<<<<<<<<<<<<<<<<|out       PRESS <<<<<<<<<<<<<<:<<<<<<|out
        crates to hop                       slide      dash

3. Evie, then Lucy                 4. Lucy, then Gigi
 in       (switch)     o            in      o   >>>>>>>>:>>>>>  \
 __|                      ____      __|         upper belt dash  ____
 PRESS <<<<<<<<<<<<       |out      PRESS <<<<<<<<<<<<<<<<<<<<<  |out
   too fast to outrun  water              lower belt, faster and faster
```

1. **The first belt.** It runs back at half her speed. Small crates ride toward
   her, and she hops them. This room is for learning what a belt does.
2. **The gate and the wall.** Halfway hangs a gate only Evie's slide gets under.
   Behind it stands a wall of light only Gigi's dash breaks. Every moment spent
   thinking or swapping costs ground.
3. **The switch.** This belt is faster than she can run. A star from Evie turns
   it round for five seconds, and it carries her ahead to its end over the water,
   where Lucy's hook hangs. Too slow, and it turns back.
4. **Two belts.** The lower one gets faster and faster. Lucy swings up to the
   upper one, which rushes ahead at a wall of light. Gigi dashes through it, and
   she jumps off before the belt ends. Then a horn sounds and the hall stands still.

An optional heart lies in room 1, close to the press, and in room 3, over the water.

## The rules

- **A belt pulls in the air as well.** Whoever jumps off a belt keeps its speed
  until she lands somewhere else. That is how it works in real life, and it
  is what stops hopping from beating the belt.
- **The press, or the water,** costs 1 health and puts her back on the ledge of
  that room, with everything in place again.
- **Repair posts** stand at the start of each room (the plan was every second one,
  but room 2 needs two sisters, so a knocked-out one must never be out of reach). They mend
  health and bring back a knocked-out sister, so nobody gets stuck.
- **A belt shows its way** with arrows that move at its speed: teal ahead, red
  back. The arrows' shape says it too, so color is never the only sign.
- **A belt that turns back** blinks and chimes for a second first, never more than
  three blinks a second.
- **Nothing squeezes her.** Crates never ride in a room with a gate or a wall.
- **Every jump against a belt** is short: at half her speed she gets only about
  45 px far instead of 92. Tests check each at its worst moment.
- Places that need a sister carry her name, symbol and color, seen from the ledge.
- Pausing stops everything.

## Speeds to start with

| | Pixels per second |
|---|---|
| She runs | 140 |
| Rooms 1 and 2 | 70, back |
| Room 3 | 230, back; 110, ahead (170 was slow enough for Gigi to dash past the switch) |
| Room 4, lower | 60, up to 120, back |
| Room 4, upper | 90, ahead |

One setting per belt. A playtest decides them.

## Look and sound

- An open hall at dusk: dark steel in front, the sunset and the sea behind it.
- The belts, press, gate and crates are ours, written by a small build script in
  the harbor's colors. No new pack and no new license.
- The press glows red and comes down slowly and steadily, in sight all the time.
- New sounds: the belt's hum, the press, the turning chime and the horn. The
  stage's song goes on.

## What it takes

- `ConveyorBelt`: a floor with a speed, which can turn round and speed up.
- The sisters: a few lines, so that a belt carries her on the ground and in the
  air, and so that a swap keeps it.
- `CargoPress`: harm at the end of a belt, and where to put her back.
- `CargoHall`: starts a room, resets it and stops it all at the end, like
  `SkyRun`. Four fixed `CameraRoom`s; no gameplay code touches the camera.
- Used again: the slide gate, the wall of light, the star switch, the grapple
  point, the repair post and the sister marks. The switch learns to turn a belt.
- Crates and belts get a `Stoppable` child, so Hush's silence works on them later.

## Tests

- The team crosses each room with real key presses, unhurt; the time in hand is
  printed.
- Standing still ends in the press, costs 1 health and restarts only that room.
- Hopping gets her no further against a belt than running does.
- Without the right sister, none of the marked places can be passed.
- In room 3, running alone never gets across. A switch hit too late turns back.
- Swapping, pausing and a knocked-out team leave nothing broken.
- The rest of the harbor, its boss and its door work as they do now.

## Order of work, one pull request each

1. **Belts and rooms 1 and 2,** playable through to the boss, with a direct link
   on the website (`?room=belt`).
2. **Rooms 3 and 4,** the hearts, the sounds and the final speeds.

A playtest between the two decides the speeds.

## What changed while building

- In rooms 3 and 4 a wall hangs from the roof in front of the ledge, open below.
  Without it Lucy could jump past the belt altogether. Evie's switch is on it.
- A star turns the belt at once, with the chime. Only turning back is announced a
  second before, because only that can surprise her.
- In room 4 the lower belt ends at a machine housing, and the short hop to the way
  out goes over water. Otherwise Lucy could get out from below, past Gigi's wall.
- Room 4's belt starts to speed up when someone steps on it, not while she looks.

## Left to the builder

Exact places, the look of the hall, how the press moves, and names of scripts not
given here.
