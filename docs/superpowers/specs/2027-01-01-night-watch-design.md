# The Night Watch: the Old Works' boss

Status: approved and built 2027-01-02. Step 4 of the [Old Works](2026-12-31-old-works-design.md).

Found while building: it patrols across the hall rather than to and fro, so
waiting behind a crate ends with being walked into. Hit in the back while it
searches, it turns round to look, so nobody can follow it and go on hitting. It
can be touched safely while it is dizzy and for half a second after. Beaten, it
lifts both crates, so nothing hides it or the door its lamp points at.

![Searching, seen, the flare, and dizzy](pictures/night_watch.png)

*A mock-up in the real hall, not the game. Top: it searches; it has seen her and
will charge. Bottom: the flare, with the shadows behind the crates; dizzy, its
lamp out.*

## In short

The robot that kept the works, still on duty, with Dirge's mark on it. It is
twice her height and sees only by its one lamp. In the yards the light was
something to stay out of. Here she chooses: **let it see her, and lead it into a
crate.**

## Goals

- The yards' lesson turned around: first hide from the light, then use it.
- Every sister can win alone. Each also has an answer of her own.
- For the first time, Hush's silence calls off a boss's attack.
- Unlike the other four: the Guardian and the crane go where she is, the
  billboard aims, Hush fights like a sister. This one has to find her first.

## Not now

- Hush's room behind it, the song, the stage's card and the ending (step 5).
- New gadgets or new moves.

## What would make it a failure

- Waiting behind a crate being the best way to fight.
- Being hit by a light that looked as if it missed.
- A bright flash. The flare swells slowly, and never goes fully white.
- Only Hush mattering. She is one answer of four.

## Approaches

1. **A watchman that must find her (proposed).** Uses the lamps and crates of the
   yards, so the stage builds up to it. The fight is hers to start, turn by turn.
2. A watchtower that stays put and controls the yards' lamps. Easy to build, but
   it is a fourth yard with a health bar.
3. A robot in total darkness, seen only by its own lamp. The best mood, but the
   player can't see what hits them.

## The fight

One screen, flat floor, and two crates on hooks, as in the yards.

| What it does | The warning | What she does |
|---|---|---|
| **Searches:** walks, its lamp sweeping the floor ahead | The light itself | Stay out of it, or step in on purpose |
| **Charges** where it saw her, and on to the wall | The light locks on and turns red, 0.7 s | Get behind a crate: it runs into that instead |
| **The flare:** everything in the light is burned | It walks to a wall, the lamp swells, 1.8 s | Stand in the shadow behind a crate |
| **Dizzy:** lamp out, head hanging | | **The opening** |

Every turn ends in an opening, so nobody has to wait for one:

| How the turn went | Opening |
|---|---|
| It ran into a crate | 2.5 s |
| It ran into the wall | 1 s |
| It found nobody in two sweeps, so it flared | 1.2 s, its lamp has to cool |

So being bold is faster than hiding. Her hits count at any time, from any side;
in an opening it is just safe to get close. Touching it, the charge and the
flare each cost 1 health. Being seen costs nothing by itself.

A crate it has hit swings up out of the way and is back for the next turn. The
other one always stays down, so there is a shadow for every flare.

**Below half health** it turns at the wall and charges a second time, the lock
takes 0.5 s and the flare 1.4 s.

## An answer from each sister

| Sister | Her answer | What it does |
|---|---|---|
| **Gigi** | Dash through its legs while it charges | Triple damage, and it trips: a full opening |
| **Evie** | A star into the pack on its back, while it hasn't seen her | Double damage. Her slide goes between its legs to get there |
| **Lucy** | Smash down on its hanging head | Triple damage |
| **Hush** | Silence while the flare swells, from close by | No flare, a full opening, and her hits count double in it |

Hush's is the brave one: her ring reaches 64 px, so she has to leave the shadow
and run at it. It has no `Stoppable`. It goes on standing there; only its lamp
goes out.

## How it ends

It isn't blown up. Dirge's mark on its chest goes out, and the robot kneels.
Its lamp comes back on, small and warm, and points at the door behind it: the
way to Hush's room. It was only ever guarding that. *(Proposed: no words.)*

## The place

- Today's last hall becomes the way in: a repair post, no robots. So losing never
  sends the team back to the yards.
- Then the boss's hall, 480 px, with the usual gates, health bar and entrance.
- Then the stage's door, until Hush's room is built.
- `?room=watch` on the website starts at that repair post.

## The look

Our own drawing, like the other bosses: an Aseprite source and its recipe. Green
and rust as the halls, a watchman's cap and cape, a staff, and a box of batteries
on its back with two green lights, so Evie's answer can be seen. Dirge's mark is
violet and the only such color on it.

## How it is built

- A `Boss` like the others, in a `BossArena`. Its lamp is a `Searchlight`, and the
  crates are `LiftingCover`s the fight itself lifts.
- New: the flare. What is drawn dark is what is safe: the crates' shadows are
  worked out once, and used both for the picture and for who is burned.
- Starting values, all `@export`: health 24 (as the billboard), sweep 2.4 s, charge
  260 px/s, the times above.

## Tests

- Each sister beats it alone with real button presses, without her answer.
- Each answer works when it should, and does nothing special at other times.
- From every spot in the hall, a shadow can be reached before the flare.
- The flare burns her in the light, never in what is drawn dark.
- Standing still anywhere doesn't win, and no corner is safe from everything.
- Silence calls off the flare and never stops the robot itself.
- Losing starts again at the repair post, with both crates down.
- A person plays it: tests can't tell whether the hunt is exciting.

## Order of work

One pull request, in this order: the drawing and sounds, the boss in a bare room
with its tests, then the hall, the way in and the link.
