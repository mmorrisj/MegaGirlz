class_name ChiptuneSong
extends Resource
## A short looping tune written as text and synthesized in code, like the
## sound effects (SfxRecipe): no audio files to license, and every note is
## editable in the Inspector. See ChiptuneChannel for the note format.
##
## Each channel is one voice; they all share the step grid (steps_per_beat
## steps per beat at bpm). The song loops after its longest channel, back to
## its start or, if it has an intro, to the end of that.

const MIX_RATE: int = 22050
## Peaks above this are rounded off instead of clipped, so the drums and
## bass can be loud. Nothing gets past LIMIT_CEILING.
const LIMIT_START: float = 0.65
const LIMIT_CEILING: float = 0.97

@export var bpm: float = 150.0
@export var steps_per_beat: int = 4
## Steps at the start that play only once: the loop returns to just after them.
@export var intro_steps: int = 0
@export var channels: Array[ChiptuneChannel] = []

## Synthesized loops by resource path, so a song is built once per run even
## though every stage load gets a fresh copy of its scene.
static var _cache: Dictionary = {}
## Songs being built in the background: resource path to SongBuilder.
static var _pending: Dictionary = {}


## The finished loop. Builds it on the spot if nobody called prepare(),
## which takes a second or so for a long song.
func get_stream() -> AudioStreamWAV:
	var key: String = _get_key()
	if _pending.has(key):
		_cache[key] = (_pending[key] as SongBuilder).finish()
		_pending.erase(key)
	if not _cache.has(key):
		_cache[key] = synthesize()
	return _cache[key]


## Starts building the loop in the background, so the game doesn't freeze
## when the song is first needed.
func prepare() -> void:
	var key: String = _get_key()
	if not _cache.has(key) and not _pending.has(key):
		var builder := SongBuilder.new(self)
		_pending[key] = builder
		builder.start()


func _get_key() -> String:
	return resource_path if not resource_path.is_empty() else str(get_instance_id())


func step_seconds() -> float:
	return 60.0 / bpm / steps_per_beat


func get_intro_seconds() -> float:
	return float(intro_steps * get_step_samples()) / MIX_RATE


## A whole number of samples, so every step is equally long.
func get_step_samples() -> int:
	return roundi(step_seconds() * MIX_RATE)


func synthesize() -> AudioStreamWAV:
	return SongBuilder.new(self).finish()


## Soft limiter: leaves quiet samples alone and squeezes loud ones.
static func limit(value: float) -> float:
	var size: float = absf(value)
	if size <= LIMIT_START:
		return value
	var room: float = LIMIT_CEILING - LIMIT_START
	return signf(value) * (LIMIT_START + room * tanh((size - LIMIT_START) / room))


## Frequency of a note name such as "A4" (440 Hz), "C#5" or "Bb3"; 0 if it
## isn't one.
static func note_hz(name: String) -> float:
	const SEMITONES: Dictionary = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
	if name.length() < 2 or not SEMITONES.has(name[0]):
		return 0.0
	var semitone: int = SEMITONES[name[0]]
	var rest: String = name.substr(1)
	if rest.begins_with("#"):
		semitone += 1
		rest = rest.substr(1)
	elif rest.begins_with("b"):
		semitone -= 1
		rest = rest.substr(1)
	if not rest.is_valid_int():
		return 0.0
	var octave: int = rest.to_int()
	return 440.0 * pow(2.0, (semitone + (octave - 4) * 12) / 12.0)
