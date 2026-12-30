class_name SongBuilder
extends RefCounted
## Turns a ChiptuneSong's notes into sound. That takes a second or two, so
## start() does it in the background: on another thread or, where the game has
## none (the web demo), a few milliseconds each frame.

## Fade at each end of a note, in seconds, so notes don't click.
const EDGE: float = 0.003
## Seconds a punchy note's pitch takes to drop most of the way.
const PUNCH_TIME: float = 0.02
## How much of each frame to use without threads, in milliseconds.
const FRAME_BUDGET: float = 4.0
## Samples written out between looks at the clock.
const CHUNK: int = 2048

## Builders sharing the frames, first come first served.
static var _queue: Array[SongBuilder] = []

var _song: ChiptuneSong
var _step_samples: int
## Notes still to add, as [channel, pitch, first step, steps].
var _notes: Array[Array] = []
var _next_note: int = 0
## Notes already worked out, as [channel, pitch, steps] to samples. Songs
## repeat most of theirs, and adding one again is much quicker.
var _tones: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _mix := PackedFloat32Array()
var _data := PackedByteArray()
var _next_sample: int = 0
var _task: int = -1


func _init(song: ChiptuneSong) -> void:
	_song = song
	_step_samples = song.get_step_samples()
	var steps: int = 0
	for channel in song.channels:
		if channel:
			steps = maxi(steps, _read_notes(channel))
	var count: int = maxi(steps * _step_samples, 1)
	_mix.resize(count)
	_data.resize(count * 2)


## Starts building in the background.
func start(use_threads: bool = not OS.has_feature("nothreads")) -> void:
	if use_threads:
		_task = WorkerThreadPool.add_task(_work.bind(INF), false, "Build a song")
		return
	_queue.append(self)
	var tree := Engine.get_main_loop() as SceneTree
	if not tree.process_frame.is_connected(_work_on_queue):
		tree.process_frame.connect(_work_on_queue)


## Builds whatever is left and returns the loop.
func finish() -> AudioStreamWAV:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_queue.erase(self)
	_work(INF)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = ChiptuneSong.MIX_RATE
	stream.stereo = false
	stream.data = _data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = _song.intro_steps * _step_samples
	stream.loop_end = _mix.size()
	return stream


func is_done() -> bool:
	return _next_sample >= _mix.size()


static func _work_on_queue() -> void:
	if not _queue.is_empty() and _queue[0]._work(FRAME_BUDGET):
		_queue.pop_front()
	if _queue.is_empty():
		(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_work_on_queue)


## Works for about `msec` milliseconds. Returns whether it is done.
func _work(msec: float) -> bool:
	var stop: float = Time.get_ticks_usec() + msec * 1000.0
	while _next_note < _notes.size():
		var note: Array = _notes[_next_note]
		# Each channel's noise starts the same, whatever the others play.
		if _next_note == 0 or _notes[_next_note - 1][0] != note[0]:
			_rng.seed = 7
		_add_note(note[0], note[1], note[2] * _step_samples, note[3])
		_next_note += 1
		if Time.get_ticks_usec() > stop:
			return false
	while _next_sample < _mix.size():
		var end: int = mini(_next_sample + CHUNK, _mix.size())
		for i in range(_next_sample, end):
			_data.encode_s16(i * 2, int(ChiptuneSong.limit(_mix[i]) * 32767.0))
		_next_sample = end
		if Time.get_ticks_usec() > stop:
			break
	return is_done()


## Lists one channel's notes. Returns how many steps it has.
func _read_notes(channel: ChiptuneChannel) -> int:
	var tokens: PackedStringArray = channel.notes.replace("\n", " ").split(" ", false)
	var i: int = 0
	while i < tokens.size():
		var length: int = 1
		while i + length < tokens.size() and tokens[i + length] == "-":
			length += 1
		var hz: float = ChiptuneSong.note_hz(tokens[i])
		if hz > 0.0:
			_notes.append([channel, hz, i, length])
		i += length
	return tokens.size()


## Adds one note into the mix.
func _add_note(channel: ChiptuneChannel, hz: float, start: int, steps: int) -> void:
	var tone: PackedFloat32Array
	if channel.wave == ChiptuneChannel.Wave.NOISE:
		tone = _make_tone(channel, hz, steps * _step_samples)  # No two alike.
	else:
		var key: Array = [channel, hz, steps]
		if not _tones.has(key):
			_tones[key] = _make_tone(channel, hz, steps * _step_samples)
		tone = _tones[key]
	for i in tone.size():
		_mix[start + i] += tone[i]


## One note's samples.
func _make_tone(channel: ChiptuneChannel, hz: float, length: int) -> PackedFloat32Array:
	var tone := PackedFloat32Array()
	tone.resize(length)
	var edge: int = maxi(int(EDGE * ChiptuneSong.MIX_RATE), 1)
	var step: float = hz / ChiptuneSong.MIX_RATE
	var phase: float = 0.0
	var noise: float = _rng.randf_range(-1.0, 1.0)
	var level: float = 1.0
	var fall: float = exp(-1.0 / maxf(channel.decay * ChiptuneSong.MIX_RATE, 1.0))
	var sustain: float = channel.sustain
	var volume: float = channel.volume
	var wave: int = channel.wave
	var duty: float = channel.duty
	# One-pole low-pass: each sample moves this share of the way to the wave.
	var follow: float = 1.0 - exp(-TAU * channel.cutoff / ChiptuneSong.MIX_RATE) if channel.cutoff > 0.0 else 1.0
	var soft: float = 0.0
	var punch: float = channel.punch
	var punch_fall: float = exp(-1.0 / (PUNCH_TIME * ChiptuneSong.MIX_RATE))
	for t in length:
		phase += step * (1.0 + punch)
		punch *= punch_fall
		if phase >= 1.0:
			phase -= 1.0
			noise = _rng.randf_range(-1.0, 1.0)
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
		elif length - t < edge:
			env *= float(length - t) / edge
		soft += (value - soft) * follow
		tone[t] = soft * env * volume
	return tone
