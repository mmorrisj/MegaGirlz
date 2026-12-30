# The final stage: Hush and the Heart

Status: proposed 2026-12-30. Hush's identity was chosen by the maintainer.

## Why

Winning all three pieces of the Heart leads nowhere yet: it beats on stage
select and the story stops. This stage finishes the game.

## Goals

- A stage that opens when the Heart is whole, and tests all three sisters.
- A last boss who is a person: Hush, the sister Dr. Vale built first.
- An ending that closes every thread of the opening, then credits.

## Not now

- Refighting earlier bosses, new enemies, playing as Hush.
- Choices or several endings. A longer game, an easy mode, co-op.

## What would make it a failure

- Hush winning by speed. Each move must be announced and avoidable.
- A sister who can't win alone, or a climb only one of them can do.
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
| Three trials | One fixed screen each, suited to Gigi, Evie, then Lucy |
| The shaft | Two screens straight up that reward all three; checkpoint |
| The Heart | The silent machine, and Hush |

- **Every sister can pass every room.** The suited sister is faster or
  gets a heart for it. If two are down, the last can still finish.
- Uses what exists: patrol, turret and swoop bots, neon signs, grapple
  points, stacked rooms. A fall in the shaft costs height, not health.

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
  alone from the floor.
- **Weaknesses: answer with the next sister.** During an opening, Evie's
  stars do double to the Gigi style, Lucy's smash triple to the Evie style,
  and Gigi's dash triple to the Lucy style. Swapping is the key, as it has
  been all game. Off the weakness, attacks do their normal damage.
- Health 28 to start with (the billboard has 24), touch damage only while
  she is attacking. A team wipe resets her, as with every boss.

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

## Look and sound

- Tower inside: Neon City's tiles in a cooler, quieter palette, dark wall
  panels, and the great silent Heart behind the last arena.
- Hush: violet suit, blue-gray hair, blank pale mask with one lit eye line.
  Her hair is new art on its own layer, unlike any of the other three.
- Lights in the tower come back on as she is beaten.
- Two songs: the climb, and Hush's own fight. Driving, like the stages. The
  ending reuses the title theme, slower.
- Nothing flashes more than 3 times a second.

## Order of work, one pull request each

1. **The unlock and the lobby:** the fourth card and a short, playable stage.
2. **The trials and the shaft.**
3. **Hush:** art, sounds, the fight and her arena.
4. **The ending:** her unmasking, the story, the roof with four, credits.
5. **Songs and polish.**

Until the ending is in, beating the stage shows Stage clear and returns to
stage select. A playtest of all three bosses is most useful before step 3.

## How we know it works

- Tests: the card appears only with a whole Heart, including from an old
  save; every room is passable by each sister alone; every attack is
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
