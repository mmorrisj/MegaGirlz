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
## Fade at each end of a note, in seconds, so notes don't click.
const EDGE: float = 0.003
## Seconds a punchy note's pitch takes to drop most of the way.
const PUNCH_TIME: float = 0.02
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
## Songs being built in the background: resource path to
## the song doing it, which also keeps that song alive until it is done.
static var _pending: Dictionary = {}

## Set by a background build; only read once its task is done.
var _built: AudioStreamWAV = null
var _build_task: int = -1


## The finished loop. Builds it on the spot if nobody called prepare(),
## which takes a second or so for a long song.
func get_stream() -> AudioStreamWAV:
	var key: String = _get_key()
	if _pending.has(key):
		var builder: ChiptuneSong = _pending[key]
		WorkerThreadPool.wait_for_task_completion(builder._build_task)
		_cache[key] = builder._built
		builder._built = null
		_pending.erase(key)
	if not _cache.has(key):
		_cache[key] = synthesize()
	return _cache[key]


## Starts building the loop on a background thread, so the game doesn't
## freeze when the song is first needed.
func prepare() -> void:
	var key: String = _get_key()
	if not _cache.has(key) and not _pending.has(key):
		_pending[key] = self
		_build_task = WorkerThreadPool.add_task(_build, false, "Build " + key)


func _build() -> void:
	_built = synthesize()


func _get_key() -> String:
	return resource_path if not resource_path.is_empty() else str(get_instance_id())


func step_seconds() -> float:
	return 60.0 / bpm / steps_per_beat


func get_intro_seconds() -> float:
	return float(intro_steps * _step_samples()) / MIX_RATE


## A whole number of samples, so every step is equally long.
func _step_samples() -> int:
	return roundi(step_seconds() * MIX_RATE)


func synthesize() -> AudioStreamWAV:
	var parsed: Array = []
	var steps: int = 0
	for channel in channels:
		var tokens: PackedStringArray = channel.notes.split(" ", false) if channel else PackedStringArray()
		var clean := PackedStringArray()
		for token in tokens:
			for part in token.split("\n", false):
				clean.append(part.strip_edges())
		parsed.append(clean)
		steps = maxi(steps, clean.size())
	var step_samples: int = _step_samples()
	var count: int = maxi(steps * step_samples, 1)
	var mix := PackedFloat32Array()
	mix.resize(count)
	for c in channels.size():
		if channels[c]:
			_render(channels[c], parsed[c], step_samples, mix)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, int(limit(mix[i]) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = intro_steps * step_samples
	stream.loop_end = count
	return stream


## Soft limiter: leaves quiet samples alone and squeezes loud ones.
static func limit(value: float) -> float:
	var size: float = absf(value)
	if size <= LIMIT_START:
		return value
	var room: float = LIMIT_CEILING - LIMIT_START
	return signf(value) * (LIMIT_START + room * tanh((size - LIMIT_START) / room))


## Adds one channel's notes into `mix`.
func _render(channel: ChiptuneChannel, tokens: PackedStringArray, step_samples: int, mix: PackedFloat32Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var edge: int = maxi(int(EDGE * MIX_RATE), 1)
	var decay_rate: float = 1.0 / maxf(channel.decay * MIX_RATE, 1.0)
	var i: int = 0
	while i < tokens.size():
		var token: String = tokens[i]
		var length: int = 1
		while i + length < tokens.size() and tokens[i + length] == "-":
			length += 1
		if token != "." and token != "-":
			var hz: float = note_hz(token)
			if hz > 0.0:
				_note(channel, hz, i * step_samples, length * step_samples, edge, decay_rate, rng, mix)
		i += length


func _note(channel: ChiptuneChannel, hz: float, start: int, length: int, edge: int,
		decay_rate: float, rng: RandomNumberGenerator, mix: PackedFloat32Array) -> void:
	var step: float = hz / MIX_RATE
	var phase: float = 0.0
	var noise: float = rng.randf_range(-1.0, 1.0)
	var level: float = 1.0
	var fall: float = exp(-decay_rate)
	var sustain: float = channel.sustain
	var volume: float = channel.volume
	var wave: int = channel.wave
	var duty: float = channel.duty
	var end: int = mini(start + length, mix.size())
	# One-pole low-pass: each sample moves this share of the way to the wave.
	var follow: float = 1.0 - exp(-TAU * channel.cutoff / MIX_RATE) if channel.cutoff > 0.0 else 1.0
	var soft: float = 0.0
	var punch: float = channel.punch
	var punch_fall: float = exp(-1.0 / (PUNCH_TIME * MIX_RATE))
	for s in range(start, end):
		var t: int = s - start
		phase += step * (1.0 + punch)
		punch *= punch_fall
		if phase >= 1.0:
			phase -= 1.0
			noise = rng.randf_range(-1.0, 1.0)
		var value: float
		if wave == ChiptuneChannel.Wave.SQUARE:
			value = 1.0 if phase < duty else -1.0
		elif wave == ChiptuneChannel.Wave.TRIANGLE:
			value = 1.0 - 4.0 * absf(phase - 0.5)
		elif wave == ChiptuneChannel.Wave.SAW:
			value = 2.0 * phase - 1.0
		else:
			value = noise
		var env: float = sustain + (1.0 - sustain) * level
		level *= fall
		if t < edge:
			env *= float(t) / edge
		elif end - s < edge:
			env *= float(end - s) / edge
		soft += (value - soft) * follow
		mix[s] += soft * env * volume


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
