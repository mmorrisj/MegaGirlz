# Lucy alone: the Deep Vault

Status: proposed 2027-01-01, waiting for approval. Chosen by the maintainer: a
full stage and a boss that only one sister can get through, and that the sister
is Lucy. Everything else here is a proposal.

![Hooks that tear loose, and the boss](pictures/deep_vault.png)

*A mock-up, not the game: the real Lucy, the pack we may use, and a boss drawn
in a minute to show the idea.*

## In short

The second search for Dr. Vale. Dirge's tracks lead under the city, to a vault
older than any robot. The floor gives way, and only Lucy falls in. For one
stage there is no swapping: her rope, her air jump and her smash, over a lake
of molten metal. At its end hangs a great bell that has been waiting.

It replaces the second search planned in the three phases design, whose idea
(obstacles that need two sisters) moves to the place where Dr. Vale is kept.

## Goals

- By the end the player swings without thinking about it.
- Being alone is felt: in the story, and in how careful she has to be.
- Every room asks for something the room before didn't.
- A timed part that only makes sense with a rope.
- About as long as Neon City.

## Not now

- The same for the other sisters. If this works, each could get one.
- New moves for Lucy. Her three are enough; if one turns out missing, we talk.
- New kinds of robots, except where a room can't do without one.

## What would make it a failure

- One missed swing costing minutes. She has nobody to take over.
- Hooks the rope reaches in one try and misses in the next.
- Swinging over and over without anything new.
- A boss that is beaten standing still on the floor with her sword.

## Approaches: how she ends up alone

1. **The floor gives way under her (proposed).** The other three call down that
   they'll find another way. Same controls, no menus, and a reunion at the end.
2. Picking one sister before the stage. More choice, but then it has to work
   for everybody, and it is no longer hers.
3. All of them go in, and hooks are simply the only way on. Nothing stops the
   others then; the player finds dead ends.

## Approaches: the timed part

1. **Whatever holds her gives way (proposed).** Hooks tear loose a moment after
   she catches them, and pillars sink once she stands on them. No clock on the
   screen: her own rope is the clock, and she picks the next hook in the air.
2. A rising flood. The final stage's climb already is that.
3. Something chasing her from behind. Close to the avalanche and the sky run.

## Approaches: the boss

1. **A bell on a chain (proposed).** It swings like she does, so her rope and
   its chain share the air. A dirge is a funeral song: a bell fits who sent it.
2. A crane with claws. We have one in the harbor.
3. A giant that climbs the shaft. Exciting, but a far bigger piece of work.

## The stage

**1. The fall.** A short street of ruins with all three, a few robots. The floor
breaks under whoever walks there, and it is Lucy who lands below. The others'
rows leave the health display. From here on the swap buttons do nothing.

**2. Four rooms, one idea each.**

| Room | What is there | What she learns |
|---|---|---|
| The gap | Two hooks over the molten lake | Let go on the way up, catch the next |
| The low ceiling | Hooks above, hanging rock between them | A short rope: catch late and close |
| The cracked floor | A shaft closed by cracked slabs | Smash through, and catch a hook while falling |
| The chimney | Ledges left and right, hooks between | Swing, let go, and use the air jump to get up |

**3. Two rooms that mix them,** with the robots we have: a turret bot shooting
across a swing, and a shield bot that only a smash from above gets past.

**4. The timed part: nothing holds.** Three legs, about 40 seconds.

- A hook tears loose **1.5 seconds** after she catches it: time for nearly one full
  swing. It shakes for the last half second.
- A pillar sinks as soon as she lands, and is gone after about two seconds.
- From the second leg on there are two ways at each step: a low, easy hook that
  leads to a long jump, or a high, harder one that leads to a short one.
- A miss costs 1 health and puts her back at the start of that leg, with every
  hook back in its place.

**5. The boss: Toll.** See below.

**6. The reunion.** The bell's fall breaks the vault door open, and the others
are behind it. Dirge's tracks lead on.

## Alone, but fair

- A repair post before every second room, before the timed part, before each of
  its legs, and before the boss.
- Falling in costs 1 health and puts her at the edge she left from, not
  at the start of the room.
- Knocked out, she starts again at the last post with full health.
- Hooks stand where their glow tells the truth: if it glows, the rope catches.
- Gadgets can be found and carried, as anywhere.

## The boss: Toll

A bell twice her height, hanging over the lake between two ledges. Two red eyes
in a slit, Dirge's mark on its side. A hook hangs over each ledge, and one sits
on its crown, which only lights when it is open.

| What it does | The warning | What she does |
|---|---|---|
| **Swings** over one ledge and back | Its eyes look there and it leans the other way | Rope to the other side, past it |
| **Tolls:** a ring of sound runs along both ledges | The clapper draws back, 0.6 s | Be in the air: a jump, or on the rope |
| **Hums** after a toll, dizzy, 2.5 s | The crown's hook lights up | **The opening:** swing up from it and smash the crown |

- **Smash on the crown:** triple damage, the bell rings by itself, and its next
  toll is called off.
- **Her sword** hurts it too, whenever it swings near. Slower, never useless.
- **Below half health** it tolls twice, so one jump isn't enough: air jump, or
  the rope. And it swings over both ledges in one go.
- The usual entrance, health bar and STAGE CLEAR. Silence can't matter here, as
  Hush isn't.

## The look

*Warped: Super Grotto Escape Pack* by Luis Zuno (ansimuz), who drew our other
stages' packs: blue temple stone, red crystals, molten metal. Its page says
CC0; the file in it allows personal and commercial use, changes and passing it
on, credit not required. It gives us tiles and three background layers. Toll and the hooks' chains are
ours to draw, like the other bosses.

Lucy is orange and so is the lake. Her hooks keep their dark ring, and the lake's
glow stays low on the screen. If she still gets lost in front of it, the lake
changes color, not she.

## The story

Before the stage: nothing new. As she falls: **LUCY!** and, once she stands,
**WE WILL FIND ANOTHER WAY DOWN.** After the door, one page: DR. VALE WAS HERE. /
THE BELL RANG WHEN SHE WAS TAKEN. Lines are first drafts.

## When it opens

Next to the Old Works, once The Heart is cleared, in any order. A place for
it on the stage select is made when the boss is in.

## How it is built

- The team already works with a single member, so Lucy's part is a team of one.
  The fall hands over from a team of three (or four) to her alone.
- New: `TearingHook` (a `GrapplePoint` that lets go of her and grows back with the
  leg), `SinkingPillar`, and the boss. The rope needs one addition: a hook can
  make it let go.
- `SkyRun`'s legs, remade for each try, are the pattern for the timed part.
- Pillars and hooks get a `Stoppable` child, as every moving thing does.
- `?room=vault` on the website starts right there from the first step on.

## Tests

- Every room and leg is finished with real button presses, by more than one
  timing of each swing.
- Each leg can be done both ways, and with a quarter second to spare per hook.
- No room can be finished without the rope.
- A miss always puts her somewhere she can go on from, with the hooks back.
- Every boss attack can be avoided from everywhere on both ledges, and no corner
  is safe from all of them.
- A person plays it. Tests can't tell whether swinging feels good.

## Order of work, one pull request each

1. **The look and the first two rooms,** through the link, Lucy from the start.
2. **The other four rooms.**
3. **The timed part.**
4. **Toll.**
5. **The fall, the reunion, a song of its own, the card.**

After step 1 the maintainer plays it: if swinging for a whole stage gets dull
there, better to know then.

**Before or after the Old Works?** Proposed: after it, so that phase 2 opens with
a finished stage. They don't depend on each other, so the order can change.

## Left to the builder

Exact places and speeds, the boss's health, the small rooms' robots, and names
of scripts not given here.
