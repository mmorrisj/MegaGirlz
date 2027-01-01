# Three phases: Hush, Dr. Vale, and the last robot

Status: approved 2026-12-31. Chosen by the maintainer: the three phases, Hush
joining the team, her sacrifice with the full power of the Heart, Dr. Vale
rebuilding her, all four on the roof in the credits, and that Hush is
playable. Everything marked *(proposed)* is ours to change.

This is the plan for the whole story. Each new stage and boss gets a design of
its own before it is built.

## Why

The story is over once Hush is beaten. This makes that the end of its first
part, and gives the player someone to lose before the real ending.

## Goals

- Finding Hush changes the game: a fourth sister to play as, not just a scene.
- Phases 2 and 3 are places to search and to fight, not only text.
- The sacrifice hurts because the player has been playing as her.
- A melancholy end that still ends well: four on the roof.
- The game on the site always has a proper ending, however much is built.

## Not now

- Playing as Hush in the first four stages. (The maintainer has since asked for a
  timed part in every stage: see the sky run design, 2026-12-31.)
- Choices, several endings, voices, or online play.
- Rocket pack and rocket board. They stay on hold (see the gadgets design).
- Comic-like story scenes: more detailed pixel-art pictures that play out the
  story panel by panel. The maintainer wants to consider these; they get a
  design of their own later. Until then, story moments are written so that a
  scene can take their place.

## What would make it a failure

- Hush making one of the other three pointless.
- The player thinking the sacrifice is a bug, or a fight they lost.
- A villain who turns up from nowhere in phase 3.
- Stopping halfway and leaving the public game on a cliffhanger.
- Being stuck because Hush is knocked out where she is needed.

## Approaches

**What Hush is after phase 1**
1. **A playable fourth sister (chosen by the maintainer).** The strongest
   story, and the most work: moves, sprites, and places that need her.
2. A helper in scenes and at set moments. Far less work, weaker loss.

**Her ability**
1. **Silence (proposed).** She stops machines for a moment. It fits her name,
   nobody else can do it, and it is what she does to the last robot.
2. Blinking through walls. Fun, but it could skip much of any stage, and it
   overlaps Gigi's dash.
3. Copying her boss styles. Those are the other three sisters' moves.

**When the ending changes**
1. **Together with the first stage of phase 2 (proposed).** Until then the
   game keeps today's ending, so it is always whole.
2. Right away. Quick, but the game would stop on "to be continued".

## The story

**The last robot: DIRGE** *(name and past proposed)*. Before the Heart, Dr.
Vale built a machine to keep robots in order. It ruled them instead, so she
shut it down and built the Heart, which cares for them. Dirge hates the Heart,
Dr. Vale, and everything she made since. It found the one daughter who had
been left in silence, and told her that breaking the Heart would make everyone
as quiet as she was. Then it took Dr. Vale.

The opening needs no change: THEN CAME HUSH. THE HEART WAS BROKEN IN THREE,
AND DR. VALE WAS GONE. It never says who took her.

**Phase 1, Hush.** The game as it is. After her mask falls:

1. BEHIND THE MASK WAS A SISTER / NO ONE HAD REMEMBERED.
2. SHE NEVER HAD A SPARK. / SO THE THREE SHARED THEIRS.
3. THE HEART BEAT AGAIN, BUT FAINTLY. / DIRGE STILL HELD ITS MAKER.
4. SO FOUR SISTERS / WENT TO FIND HER.

A faint Heart explains why there are still hostile robots.

**Phase 2, Dr. Vale.** They search two places, then break into where she is
kept, and free her. She says what Dirge is and where it went.

**Phase 3, the last robot.** Dr. Vale guides them to Dirge. Beaten, it
starts to pull every robot down with it, and only the whole Heart could stop
it. Hush takes that power into herself.

1. The player has Hush, alone. The way back is shut; the others are behind it.
2. She walks to the Heart. The only button that does anything is her ability.
3. She uses it, and everything goes silent: music, sounds, Dirge, and her.
4. SHE HAD ONCE WANTED THE WORLD QUIET. / THIS TIME SHE ASKED IT ONLY ONCE.
5. The three stand on the roof at dusk, with a gap where she stood.
6. DR. VALE HAD BUILT HER FIRST. / SHE KNEW EVERY PIECE.
7. THE THREE SHARED THEIR SPARKS AGAIN.
8. Sunrise, all four on the roof, the credits.

Lines are first drafts, *(proposed)*.

## Playing as Hush

- **Weapon:** her sword, with the same slashes as Gigi and Lucy.
- **Silence (ability button):** a ring spreads about 64 px around her. Small
  robots, shots, moving ledges and machines inside it stop for 2 seconds.
  She needs 3 seconds before she can do it again.
- **What it is for:** a stopped robot can be stood on or walked past; a
  stopped ledge or crusher can be crossed.
- **Bosses don't stop.** Like the others, she gets a weakness of her own on
  each new boss: one announced attack that her silence cancels.
- **Her mark:** a closed eye in violet, next to Gigi's blade, Evie's star and
  Lucy's rope ring. Her violet must stay clear of Evie's magenta.
- Fourth in the swap order. She has as much health as the others.
- She can carry gadgets, like the others.
- Where she is required, repair posts stand before it, as in The Heart.

**What is there and what isn't.** The party, swapping and the health display
already work with any number of sisters. Of the 17 poses a sister has, her
picture file has 2 (standing and dashing); 15 are missing. The sisters
share one body, and her poses started from it, so most of the work is her hair
in each pose. She doesn't need the slide, rope or rising-slash poses, but does
need one for the silence.

## Stages

| Phase | Stage | What is new |
|---|---|---|
| 1 | The four there are now | Only the ending |
| 2 | A first search | Learning Hush, alone and then with one sister at a time |
| 2 | A second search | One sister alone: Lucy (approved 2027-01-01, see the Deep Vault design; before that, obstacles that need two sisters together) |
| 2 | Where Dr. Vale is kept | All four, a boss, and Dr. Vale freed |
| 3 | Dirge's own place | The exam for all four, then Dirge, then the Heart |

- Four new stages, against the four we have. That roughly doubles the game.
- Where they are and what they look like depends on art we may use. Each
  stage's design names a pack and checks its license first.
- Dirge's mark can be seen in every phase 2 stage, so it isn't a surprise.
- Dr. Vale needs a picture: small, standing, a few poses. New art.

**Opening them.** The two searches open once The Heart is cleared, the third
stage once both are, the last one after that. `needs_whole_heart` on
`StageInfo` becomes a list of stages to clear first. Saves don't change: who
has beaten Hush already goes straight on to phase 2.

**The title.** From the change of ending on, Hush leaves the roof after phase
1, so that seeing four there means the whole story is done.

## Tests

- Silence stops what it should, for the right time, and nothing stays stopped.
- Every obstacle for her opens for her and for no one else, and no other
  obstacle opens for her silence.
- Each new stage can be finished with real button presses.
- Stages open in order, from old saves too.
- The sacrifice can't be skipped by accident, failed, or got stuck in, and
  pausing or quitting halfway leaves the save as it was.
- The older stages keep three sisters and play as before.
- A person plays it: tests can't judge whether the ending lands.

## Order of work, one pull request each

1. **Hush's poses.** Her missing pictures, with a preview to approve.
2. **Hush in the test room:** the fourth sister and her silence.
3. **The first search:** its own design, then its rooms and boss, in several
   small steps. The last step also changes the ending of phase 1.
4. **The second search**, the same way.
5. **Where Dr. Vale is kept**, with her picture and the scene that frees her.
6. **Dirge's place and the fight.**
7. **The sacrifice, the rebuilding and the credits.**

Songs come with each stage. After step 2 the maintainer plays as Hush and
decides whether silence is fun. If not, only two steps have to change.

## Left to the builder

Exact numbers for the silence, room layouts, script names, and how a robot is
told to stop.
