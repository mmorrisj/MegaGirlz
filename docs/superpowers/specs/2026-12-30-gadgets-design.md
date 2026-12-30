# Gadgets: robotic attachments with a few uses

Status: approved 2026-12-30. Chosen by
the maintainer: abilities that are picked up, belong to the sister who took
them, have a use limit and are robotic attachments (rocket pack, rocket
board, cannon arm); and that levels and enemies grow along with them.

Bundle 1 is worked out here. Bundles 2 and 3 are outlines; each gets its own
design once bundle 1 has been played.

## Why

The sisters' moves never change during a stage, so every try at a stage plays
the same way. A gadget gives a short burst of something new, and a choice that
suits this game: which sister should have it.

## Goals

- A pickup that visibly changes a sister and feels powerful for a few uses.
- Choosing who takes it matters, because she keeps it through swaps.
- New ground and a new robot with each gadget, so stages stay challenging.
- Small steps: each one playable by itself.

## Not now

- Gadgets that behave differently for each sister.
- Carrying gadgets between stages, a shop, upgrades, or more than one each.
- More health or damage for the robots and bosses there are today.
- Changes to The Heart.

## What would make it a failure

- Being stuck without a gadget. Nothing may need one.
- Bosses that fall to a saved-up gadget instead of to the sisters' moves.
- Pressing the wrong button and wasting a use.
- Not being able to tell who carries what, or how much is left.
- A gadget so good that the sisters' own moves stop mattering.

## Approaches

**How a gadget joins a sister**
1. **A part added to her (chosen).** Her dash, slide and rope are already
   separate `SisterAbility` children. `Gadget` is one more, added when she
   picks it up and removed when it is used up. Needs `Sister` to accept
   abilities during play; today she lists them once at the start.
2. All gadgets built into every sister and switched on. Simpler at first, but
   each new gadget makes every sister heavier.
3. A separate object that follows her. Never lines up with her poses.

**How it is drawn**
1. **One more layer on the shared body (chosen).** The three sisters share
   one body in `sisters.aseprite`, so a cannon drawn once per frame fits all
   three. It goes through `sprites.toml` like their hair and shows through
   the `SpriteOverlay` we have.
2. One picture moved to a point set for each frame. Less drawing, but the arm
   turns in many poses and a stiff picture would slide off it.

**How it is used**
1. **Its own button (chosen):** I or C on the keyboard, Y on a controller.
2. Replace the ability button while she carries one. No new button, but it
   takes away her dash, slide or rope exactly when she might need it.

## The rules

- The sister on stage takes what she touches and keeps it when swapped out.
- One each. Taking the same kind fills it up; another kind replaces it.
- When the last use is spent it pops off in sparks.
- It is lost when she is knocked out, and gone when the stage ends.
- Falling into a pit costs health as today, and the gadget stays unless that
  knocks her out.
- When the whole team is knocked out, the stage's gadget pickups come back.
- Pressing the button without a gadget does nothing. A press that can't do
  anything (shots at their limit, a menu, a room change) costs no use.
- The Heart has no gadget pickups. As nothing carries over, it stays as it is
  with no special rule.

**On screen:** right of her health pips, a small icon and one dot per use left,
in her row. Her sisters' stay visible but dim, like their health.

**The pickup:** a small machine in a glowing frame, larger than a heart. The
first time she takes one, its name and the button show at the bottom of the
screen, like the rope's hint, until she uses it.

## Bundle 1: the cannon arm, the shield bot, the cave

### Cannon arm (5 shots)

- A big, slow, glowing shot, straight ahead. She is pushed back a little.
- 3 damage. It goes on through any robot it destroys and stops at one it
  doesn't. Of today's small robots, all fall to one shot.
- One shot on screen at a time, so a panicked press wastes nothing.
- Breaks a shield bot's shield, and cracked rock (below).
- Bosses take 1, like a sword hit, with no weakness bonus. Five shots are
  then 5 of the Guardian's 16: a help, not a way around the fight.
- She can fire on the ground and in the air, but not mid-ability.

### Shield bot

- 3 health. It walks slowly back and forth, with a shield as tall as itself
  in front.
- Attacks from the front bounce off with a clang and a spark, and do nothing.
  From behind or above they count.
- When she comes close in front, its eye glows for 0.6 s, then it shoves
  forward 40 px, shield first. After that it stands open for 0.8 s.
- It takes 0.5 s to turn around, so getting behind it pays.
- **Everyone has an answer without the cannon:** Gigi dashes past it (the
  dash's own hit bounces off the shield) and strikes from behind; Evie slides past it and throws back; Lucy smashes it
  from above. Any of them can also jump over, or wait for the shove.
- The cannon breaks the shield for good; what is left is an easy target.

Needs one change to shared code: a `Hurtbox` can be told to block a hit by
where it came from, and says so, so that a shuriken stops at the shield. Today
a hit that doesn't count is flown through.

### The cave

About three screens between the last pit and the boss's bridge. The checkpoint
island, the bridge and the Guardian move right by as much; nothing before them
changes. The art pack has cave walls we haven't used. (It has no ruins, so the
"guarded ruin" first talked about becomes a cave.)

1. **The mouth:** one shield bot alone on flat ground with room to jump over
   it. The gadget waits just behind it, so everyone meets the bot without it.
2. **The hall:** a shield bot below and a swoop bot above, then a turret bot
   behind a shield bot. The cannon makes this quick; without it, it takes
   swapping.
3. **The way out:** a wall of cracked rock hides a heart, in a side pocket. The
   cannon opens it. The way on is open to all.

A checkpoint stands at the mouth, so the walk back is never long.

### Sound and look

- The shot glows in her signature color; so does the light on the cannon.
- New sounds: pickup, shot, clang, shield breaking, cannon popping off. All
  are `SfxRecipe`s like the others.
- Nothing flashes more than 3 times a second.

## Bundles 2 and 3, in outline

| | Gadget | Robot | New ground |
|---|---|---|---|
| Sunset Harbor | **Rocket pack**, 3 boosts: a strong burst upward in mid-air | **Hover mine**: drifts, warns, bursts when she is near | A tall ship's mast: a slow way for all, a high one for the pack |
| Neon City | **Rocket board**, about 6 s: a fast ride that breaks small robots | **Chaser bot**: comes along the ground from behind | A long highway, with ledges above for those without the board |

Known questions for their designs:
- The pack must not skip rooms or leave the top of the screen, and the stage's
  optional hearts, one per sister's move, must not come too cheaply.
- The board needs new poses, and it is unclear what swapping while riding does.
  It is the largest of the three and may turn out not to be worth it.

## Tests

- The sister who takes it keeps it through swaps; knocked out, she loses it.
- Uses count down, it leaves at zero, and wasted presses cost nothing.
- Same kind refills, another replaces, a team knock-out brings pickups back.
- Shots go through what they destroy and take 1 from each boss.
- The shield blocks from the front only, and each sister can beat the bot
  without the cannon, played with real button presses.
- The cave can be crossed from end to end without the cannon.
- The keyboard and controller buttons don't clash with any other.

## Order of work, one pull request each

1. **The system and the cannon arm**, tried in the test room: pickup, button,
   counter, art, sounds.
   As built: pressing the button mid-slash also does nothing and costs nothing.
   She has a new `cannon_fire` pose with her arm level. The clang and the shield
   break sounds come with the shield bot, the first thing to need them.
2. **The shield bot**, also in the test room.
   As built: it has a room of its own, `shield_bot_room.tscn` (the test room
   plus the bot), so it doesn't get in the way of the other tests. "From above"
   means over it: a hop and a slash from in front still bounces off, and so
   does a smash that lands in front of the shield. It also turns to face a
   sister behind it, which takes the same 0.5 s.
3. **The cave** in Magic Cliffs, with both in it.
   As built: the cannon waits on the floor behind the first shield bot, where a
   shot flies level at the next one (from a step it would pass over). Low
   steps keep each robot in its own room. The heart shows through behind
   the cracked rock, as a tease. The rock's cracks glow in the pickup's color
   to hint at what opens it; every other attack bounces off.
4. **Playtest.** The maintainer decides whether bundles 2 and 3 go ahead.

Playing Magic Cliffs as it is before step 3 would help to pitch the cave right.
