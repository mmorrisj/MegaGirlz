class_name SfxRecipe
extends Resource
## A retro sound effect described by a handful of numbers, synthesized in
## code (the sfxr approach). No audio files to license, and every sound can
## be tuned in the Inspector.
##
## The sound is one oscillator whose pitch slides from start_hz to end_hz
## while a short attack and a falling decay shape its volume.

enum Wave { SQUARE, SAW, TRIANGLE, SINE, NOISE }

const MIX_RATE: int = 22050

@export var wave: Wave = Wave.SQUARE
## Pitch at the start and end of the sound; the slide is exponential, which
## the ear hears as an even sweep.
@export_range(20.0, 8000.0) var start_hz: float = 440.0
@export_range(20.0, 8000.0) var end_hz: float = 440.0
@export_range(0.01, 2.0) var duration: float = 0.15
## Fraction of the duration spent fading in. Keep a little to avoid clicks.
@export_range(0.0, 1.0) var attack: float = 0.02
## Higher values make the tail fall away faster (1 is a straight line).
@export_range(0.5, 4.0) var decay_curve: float = 2.0
## Square wave pulse width; 0.5 is hollow, small values are thin and nasal.
@export_range(0.05, 0.5) var duty: float = 0.5
## Vibrato depth (fraction of pitch) and speed. 0 depth turns it off.
@export_range(0.0, 0.5) var vibrato_depth: float = 0.0
@export_range(0.0, 40.0) var vibrato_hz: float = 0.0
## Peak amplitude, 0 to 1. Leave headroom: several sounds can overlap.
@export_range(0.0, 1.0) var volume: float = 0.5

var _stream: AudioStreamWAV


## True once the sound has been synthesized, so playing it costs nothing.
func is_synthesized() -> bool:
	return _stream != null


## Returns the synthesized sound. Built on first use, then cached.
func get_stream() -> AudioStreamWAV:
	if _stream == null:
		_stream = synthesize()
	return _stream


## The same sound over and over, for something that keeps running.
func get_loop() -> AudioStreamWAV:
	var loop: AudioStreamWAV = get_stream().duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = loop.data.size() / 2
	return loop


func synthesize() -> AudioStreamWAV:
	var count: int = maxi(int(duration * MIX_RATE), 1)
	var data := PackedByteArray()
	data.resize(count * 2)
	# Seeded so the same recipe always makes the same sound.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var phase: float = 0.0
	var noise: float = rng.randf_range(-1.0, 1.0)
	var attack_samples: int = int(attack * count)
	for i in count:
		var t: float = float(i) / count
		var hz: float = start_hz * pow(end_hz / start_hz, t)
		if vibrato_depth > 0.0:
			hz *= 1.0 + vibrato_depth * sin(TAU * vibrato_hz * i / MIX_RATE)
		phase += hz / MIX_RATE
		if phase >= 1.0:
			phase -= floorf(phase)
			# Noise holds one random value per cycle, so pitch still matters.
			noise = rng.randf_range(-1.0, 1.0)
		var envelope: float = pow(1.0 - t, decay_curve)
		if i < attack_samples:
			envelope *= float(i) / attack_samples
		var sample: float = _oscillate(phase, noise) * envelope * volume
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream


func _oscillate(phase: float, noise: float) -> float:
	match wave:
		Wave.SQUARE:
			return 1.0 if phase < duty else -1.0
		Wave.SAW:
			return 2.0 * phase - 1.0
		Wave.TRIANGLE:
			return 1.0 - 4.0 * absf(phase - 0.5)
		Wave.SINE:
			return sin(TAU * phase)
		_:
			return noise
