class_name ChiptuneChannel
extends Resource
## One voice of a ChiptuneSong: a line of notes on the song's step grid and
## the sound that plays them.
##
## Notes are space-separated tokens, one per step: a note name such as
## "A4", "C#5" or "Bb3"; "." for silence; "-" to hold the previous note.
## Line breaks are just spaces, so a bar per line reads well.

enum Wave { SQUARE, TRIANGLE, SAW, NOISE }

@export_multiline var notes: String = ""
@export var wave: Wave = Wave.SQUARE
## Square pulse width: 0.5 is hollow, 0.25 and 0.125 are thinner.
@export_range(0.05, 0.5) var duty: float = 0.25
@export_range(0.0, 1.0) var volume: float = 0.3
## Seconds for a note to fall from its peak toward the sustain level.
@export var decay: float = 0.15
## Softens the wave above this pitch, in Hz, which takes the harsh edge off a
## square or saw. 0 leaves it raw.
@export var cutoff: float = 0.0
## Starts each note this many times higher and drops it to its pitch within
## a few hundredths of a second, like a kick drum. 0 is a plain note.
@export var punch: float = 0.0
## Level a held note settles at, as a fraction of its peak (0 for drums).
@export_range(0.0, 1.0) var sustain: float = 0.6
