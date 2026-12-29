class_name MusicPlayer
extends AudioStreamPlayer
## Plays a ChiptuneSong on a seamless loop from the moment it enters the
## tree. Keeps playing while the game is paused (pause menu, room
## transitions), and can fade out (e.g. when the boss falls, so the Stage
## clear jingle plays alone).

@export var song: ChiptuneSong
## Start where the loop begins, leaving out the song's intro if it has one.
@export var starts_at_loop: bool = false


## Its own volume setting. In _init(), so a scene can still pick another bus.
func _init() -> void:
	bus = VolumeSettings.MUSIC


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if song:
		stream = song.get_stream()
		play(song.get_intro_seconds() if starts_at_loop else 0.0)


## Jumps past the song's intro, to where its loop begins.
func skip_intro() -> void:
	play(song.get_intro_seconds())


## Fades to silence over `seconds`, then stops.
func fade_out(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "volume_db", -60.0, seconds)
	tween.tween_callback(stop)
