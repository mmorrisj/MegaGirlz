class_name MusicPlayer
extends AudioStreamPlayer
## Plays a ChiptuneSong on a seamless loop from the moment it enters the
## tree. Keeps playing while the game is paused (pause menu, room
## transitions), and can fade out (e.g. when the boss falls, so the Stage
## clear jingle plays alone).

@export var song: ChiptuneSong
## Start where the loop begins, leaving out the song's intro if it has one.
@export var starts_at_loop: bool = false


## How far the song may be from keep_time()'s clock, in seconds.
const MAX_DRIFT: float = 0.15

## Where in the song playback last started, and when (Time.get_ticks_msec()).
## get_playback_position() can't be used for this: in a browser it runs fast.
var _started_from: float = 0.0
var _started_msec: int = 0
## Seconds from playing a sound to hearing it. Asked for once: it is slow.
var _latency: float = 0.0
## The volume set in the scene, to come back to after a fade.
var _full_volume_db: float = 0.0
var _fade: Tween = null
## Browsers hold all sound back until the first click or key.
var _is_held_back: bool = OS.has_feature("web")


## Its own volume setting. In _init(), so a scene can still pick another bus.
func _init() -> void:
	bus = VolumeSettings.MUSIC


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_full_volume_db = volume_db
	if song:
		stream = song.get_stream()
		_latency = AudioServer.get_output_latency()
		play_from(song.get_intro_seconds() if starts_at_loop else 0.0)


func _input(event: InputEvent) -> void:
	if _is_held_back and event.is_pressed():
		_is_held_back = false
		_started_msec = 0  # So keep_time() starts it again, in step.


## Plays the song from `seconds` on.
func play_from(seconds: float) -> void:
	_started_from = seconds
	_started_msec = Time.get_ticks_msec()
	play(seconds)


## Cuts to the start of another song, at full volume.
func change_song(to: ChiptuneSong) -> void:
	if _fade:
		_fade.kill()
	volume_db = _full_volume_db
	song = to
	stream = song.get_stream()
	play_from(0.0)


## Jumps past the song's intro, to where its loop begins.
func skip_intro() -> void:
	play_from(song.get_intro_seconds())


func _get_played_seconds() -> float:
	return _started_from + (Time.get_ticks_msec() - _started_msec) / 1000.0


## How much of the song has come out of the speakers, for things that must land
## on a beat. A little behind what has been played: sound takes time to get out.
func get_heard_seconds() -> float:
	return _get_played_seconds() - _latency


## For scenes timed to their song: call it every frame with how long the scene
## has run. When the game stutters the music plays on without it; this jumps
## the song back in step. Returns whether it had to.
func keep_time(seconds: float) -> bool:
	if not playing or seconds >= stream.get_length() or absf(_get_played_seconds() - seconds) <= MAX_DRIFT:
		return false
	play_from(seconds)
	return true


## Fades to silence over `seconds`, then stops.
func fade_out(seconds: float) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "volume_db", -60.0, seconds)
	_fade.tween_callback(stop)
