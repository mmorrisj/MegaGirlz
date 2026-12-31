# The final stage: Hush and the Heart

Status: approved 2026-12-30. Chosen by the maintainer: who Hush is,
obstacles that need one sister's ability, and a moving, timed section.

## Why

Winning all three pieces of the Heart leads nowhere yet: it beats on stage
select and the story stops. This stage finishes the game.

## Goals

- A stage that opens when the Heart is whole, and is the hardest so far.
- Obstacles only one sister can handle, so the player must swap.
- A section where the stage itself moves and time runs out.
- A last boss who is a person: Hush, the sister Dr. Vale built first.
- An ending that closes every thread of the opening, then credits.

## Not now

- Refighting earlier bosses, new enemies, playing as Hush.
- A time limit on the rest of the stage, or changes to earlier stages.
- Choices or several endings. A longer game, an easy mode, co-op.

## What would make it a failure

- Hush winning by speed. Each move must be announced and avoidable.
- Getting stuck because the sister an obstacle needs is knocked out.
- Not being able to tell which sister an obstacle needs.
- Losing more than a minute of progress to one mistake.
- An ending that feels like punishing Hush rather than bringing her home.

## Approaches

**Who Hush is**
1. **The forgotten sister (chosen by the maintainer).** Explains the crime,
   ends kindly, and turns the last fight into a test of swapping.
2. Dr. Vale herself, taken over. The bigger twist, but a darker fight.
3. The silence itself, a giant mask. Lots of new art and nobody to save.

**How she is built** (our call)
1. **A `Boss` that reuses the sisters' pictures (proposed).** `Hush` extends
   `Boss` like the other three, so the arena, health bar and reset work
   unchanged. Her sheet is one more entry in `sprites.toml`.
2. A `Sister` driven by a pretend player. Shares the moves too, but bosses
   need slower, announced versions, and every later change to the sisters
   would change the boss.

## The story

Dr. Vale's first robot daughter was built before the Heart, so she never
had a spark. When the Heart came and then three more daughters, Hush was
left in the silence. She broke the Heart to make the world as quiet as she
was. She kept Dr. Vale safe; she wanted to be remembered, not to hurt her.

Nothing in the opening has to change.

## Opening the stage

- When all three pieces are won, the Heart on stage select beats and a
  fourth card, THE HEART, slides in under the cursor. It isn't shown
  earlier, not even as a locked card.
- `StageInfo` gains `needs_whole_heart`. Whether it is open is worked out
  from the cleared stages, so the save file doesn't change and progress
  already saved counts.

## The stage

The inside of the skyscraper on the title screen. Shorter than Neon City.

| Section | What happens |
|---|---|
| Lobby | Safe start and a few bots; checkpoint |
| Three trials | One fixed screen per sister. Learn her obstacles, no clock |
| The rising dark | The screen climbs by itself for about 50 seconds |
| The Heart | A quiet room, a checkpoint, then Hush |

```
                          [ the Heart: Hush ]
                          [ rising dark, 5 screens up ]
 lobby > Gigi > Evie > Lucy > repair post ^
```

This stage breaks the rule of the first three, where every sister can pass
every room. It is the exam, so here the right sister is required.

### Obstacles that need one sister

| Sister | Obstacle | What gets through |
|---|---|---|
| Gigi | Energy barrier: pushes everyone else back | Her dash |
| Gigi | Ceiling hatch over a ledge | Her rising slash |
| Evie | Low duct | Her slide |
| Evie | Switch up out of reach, at an angle | A star thrown diagonally |
| Lucy | Cracked floor | Her smash |
| Lucy | A gap too wide to jump or dash | Her rope |

- **Easy to read:** each obstacle glows in that sister's color and carries
  her own symbol, so color is never the only sign.
- **The wrong sister loses time, not health.** The gap is the exception: a
  fall there costs 1 health, as pits always do. (As built, the repair post
  she returns to gives it back, so a fall costs only time.)
- Bots and neon signs make the trials harder once the obstacle is clear.
- The first obstacle in each trial is simple; the last combines both. (As
  built: not in Lucy's room, where one screen has no space for a third.)
- An obstacle that has given way stays open, so everyone can go back.

### Never stuck: repair posts

Today a knocked-out sister stays down until the whole team falls. With
required sisters that could leave the player stuck, so this stage's
checkpoints are repair posts: touching one brings everyone back at full
health, as often as needed. There is one before each trial, before the
rising dark and before Hush. The way back to a post is always open.

### The rising dark

Hush shuts the tower down from below. Its lights go out floor by floor and
the screen climbs at a steady pace, while the darkness follows at its
bottom edge.

- **The time limit is visible twice:** the dark edge, and a countdown at
  the top of the screen (about 50 seconds). Both show the same clock.
- **The stage moves:** lift platforms, sliding ledges and neon signs.
- **Six required swaps,** each obstacle type once, in a new order. Each is
  on screen at least 3 seconds before it must be passed.
- **Missing it** (caught by the dark, or a needed sister is down) costs the
  active sister 1 health and restarts this section at its repair post.
- **No bots here.** The clock and the swaps are the challenge.
- Pausing stops the clock. Nothing can crush her against a wall or ceiling.
- Starting speed 24 px/s, one number to tune. A player who swaps promptly
  should finish each step with about 2 seconds to spare.

For the builder: a `CameraRoom` whose limits move, still owned by
`RoomCamera`, so no gameplay code sets the camera.

As built: the order is Evie's shutter, Gigi's hatch, Lucy's gap, Evie's
switch, Gigi's barrier, Lucy's cracked floor. The clock reads 52 seconds and
starts 2.5 seconds after she walks in. The repair post gives back the health a
miss costs, so a miss really costs the time.

## Hush

One fixed screen, flat floor, no pits. She is a sister's size and moves
like one. She fights in three styles, and a beam in that sister's color
plus a colored outline shows which. Each style also has its own pose, so
color is never the only sign.

| Style | Warning | Attack | How to avoid it | Opening |
|---|---|---|---|---|
| Gigi | Crouches, sword back, 0.7 s | Dashes across the floor | Jump over | Skids at the far side, 1.2 s |
| Evie | Raises her arm, 0.7 s | Three stars: level, diagonal, up | Stand between the lines | Out of stars, 1.2 s |
| Lucy | Leaps; a marker shows where, 0.7 s | Smashes down, with a short shockwave | Move away, or jump the wave | Sword stuck in the floor, 1.6 s |

- **Below half health** she links two styles before resting, with warnings
  of 0.5 s. Her mask cracks at half health, so the change is easy to see.
- She never uses the same style twice in a row.
- **Any hit counts** while she isn't mid-attack, so every sister can win
  alone from the floor. A sister down mid-fight never makes it unwinnable.
- **Weaknesses: answer with the next sister.** During an opening, Evie's
  stars do double to the Gigi style, Lucy's smash triple to the Evie style,
  and Gigi's dash triple to the Lucy style. Swapping is the key, as it has
  been all game. Off the weakness, attacks do their normal damage.
- Health 28 to start with (the billboard has 24), touch damage only while
  she is attacking. A team wipe resets her, as with every boss.

As built: Evie's opening is 1.6 seconds, not 1.2, because her level star is
still crossing the floor when it starts. Between her lines means a jump over
the level star. The short wave runs 64 px to each side. Her pictures have a
source file of their own (`assets/enemies/hush/hush.aseprite`), started from
the sisters' body, so her hair and mask are real layers. The quiet room is the
top of the climb, and its repair post is the fight's checkpoint. It lights as
soon as she stands on the top floor, so a step back into the shaft doesn't cost
the climb. When her mask falls, the great machine around the Heart lights up,
then Stage clear.

## The end of the fight

At zero health she isn't destroyed. She drops to one knee and the mask
falls. The gates open, the screen stays calm, and the sisters' sparks
light the Heart. Then the ending starts; there is no door.

## The ending

The same screen as the opening, with new lines. Any button skips it.

1. BEHIND THE MASK WAS A SISTER / NO ONE HAD REMEMBERED.
2. SHE NEVER HAD A SPARK. / SO THE THREE SHARED THEIRS.
3. THE HEART BEAT AGAIN, / AND THE ROBOTS REMEMBERED.
4. DR. VALE CAME HOME / TO FOUR DAUGHTERS.

Then the title's rooftop at sunrise with all four standing still, hair in
the wind, Hush without her mask, and the credits rolling beside them. The
credits name the art packs from `CREDITS.md`. It ends at the title, where
Hush stays on the roof from then on.

Dr. Vale is not drawn; there is no art for her, and the story works in
words. (Our call.)

As built: finishing the stage fades to black, with no Stage clear, and is
saved before the ending starts. One press skips the story to the rooftop, a
second goes to the title. The ending's song is the title's, slowed from 144 to
98 beats a minute, softer, and it runs on from the story into the credits.

## Look and sound

- Tower inside: Neon City's tiles in a cooler, quieter palette, dark wall
  panels, and the great silent Heart behind the last arena.
- Hush: violet suit, blue-gray hair, blank pale mask with one lit eye line.
  Her hair is new art on its own layer, unlike any of the other three.
- Lights in the tower come back on as she is beaten.
- Two songs: the climb, and Hush's own fight. Driving, like the stages. The
  ending reuses the title theme, slower.
  As built: the climb's song steps up in key twice as time runs out and starts
  its last chorus with ten seconds left. Hush's is the title's tune gone dark,
  with a quiet, lonely part in the middle. Between the two it is silent.
- Nothing flashes more than 3 times a second.

## Order of work, one pull request each

1. **The unlock and the lobby:** the fourth card and a short, playable stage.
2. **The trials:** the six obstacles and the repair posts.
3. **The rising dark.**
4. **Hush:** art, sounds, the fight and her arena.
5. **The ending:** her unmasking, the story, the roof with four, credits.
6. **Songs and polish.**

Until the ending is in, beating the stage shows Stage clear and returns to
stage select. A playtest of all three bosses is most useful before step 4.

## How we know it works

- Tests: the card appears only with a whole Heart, including from an old
  save; each obstacle opens for its sister and move, and for nothing else; a
  knocked-out sister is back after a repair post; the rising dark can be
  finished at its real speed, restarts cleanly, and stops while paused; every attack is
  announced and can be avoided; each weakness, and only in its style; no
  style twice in a row; the reset after a team wipe; the ending plays, can
  be skipped, and returns to the title with Hush there.
- Pictures of every room and of each style with each sister.
- The existing suite stays green, in source and exported form.
- A person plays it: tests can't judge difficulty, or whether the ending
  lands.

## Left to the builder

Exact rooms, platform positions and enemy counts, timings within reason,
the shape of Hush's hair, and the names of scripts not given here.
