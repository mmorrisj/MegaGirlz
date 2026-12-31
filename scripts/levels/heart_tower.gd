extends Node2D
## The Heart, the final stage: the inside of the title screen's skyscraper.
## A lobby, a room for each sister's moves, the timed climb, and Hush at the
## top. When her mask falls, the sisters' sparks light the Heart again, and the
## stage fades into the ending, which Main shows.

## Emitted when the stage is over.
signal finished
## Emitted when the Heart is lit: the stage is won.
signal cleared

@export var party: Party
@export var boss: Hush
## The silent Heart on the wall behind Hush.
@export var heart_machine: HeartMachine
@export var music: MusicPlayer
## Covers the screen; it fades in at the end.
@export var fade: ColorRect
@export var arena: BossArena
## The climb's song. Its last chorus starts as the countdown turns red.
@export var climb_song: ChiptuneSong = preload("res://assets/audio/music/climb.tres")
## Hush's own song: the title's tune, gone dark.
@export var hush_song: ChiptuneSong = preload("res://assets/audio/music/hush.tres")
## Played by the ending, which follows this stage.
@export var ending_song: ChiptuneSong = preload("res://assets/audio/music/ending.tres")
@export var room_camera: RoomCamera
@export var rising_dark: RisingDark
## Lights as soon as she is up, so a step back into the shaft doesn't cost
## the climb.
@export var top_post: Checkpoint
## How far below the current room's screen she has fallen out.
@export var fall_margin: float = 38.0
## Seconds the sparks fly, the Heart takes to light, everyone looks at it, and
## the screen fades to black.
@export var spark_time: float = 1.4
@export var light_time: float = 1.6
@export var finish_delay: float = 2.0
@export var fade_time: float = 0.8
## Seconds the music takes to fall silent after the climb and the fight.
@export var hush_time: float = 1.5

## The song playing now; null for silence.
@onready var _song: ChiptuneSong = music.song
@onready var _stage_song: ChiptuneSong = music.song


func _ready() -> void:
	boss.defeated.connect(_on_boss_defeated)
	boss.unmasked.connect(_on_boss_unmasked)
	rising_dark.caught.connect(party.fall_into_pit)
	rising_dark.escaped.connect(_on_climb_escaped)
	# In the order they are needed. The way up leaves time for all three.
	for song: ChiptuneSong in [climb_song, hush_song, ending_song]:
		song.prepare()


func _physics_process(_delta: float) -> void:
	if room_camera.has_fallen_out(fall_margin):
		party.fall_into_pit()
	_update_music()


## The menu stops the climb but not its song: puts it back in step.
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and is_node_ready() and _song == climb_song and rising_dark.is_climbing():
		music.keep_time(rising_dark.get_elapsed())


func _update_music() -> void:
	var song: ChiptuneSong = _pick_song()
	if song == _song:
		return
	_song = song
	if song:
		music.change_song(song)
	else:
		music.fade_out(hush_time)


## The song for where they are. It is silent between the climb and Hush.
func _pick_song() -> ChiptuneSong:
	if arena.state == BossArena.State.FIGHTING:
		return hush_song
	if arena.state == BossArena.State.CLEARED or rising_dark.has_escaped():
		return null
	return climb_song if rising_dark.is_climbing() else _stage_song


func _on_climb_escaped() -> void:
	top_post.reach(party.get_active())


func _on_boss_defeated() -> void:
	# Nothing may hurt them once she is beaten.
	for sister in party.members:
		sister.get_hurtbox().make_invulnerable(60.0)


func _on_boss_unmasked() -> void:
	var sparks := SparkFlight.new()
	add_child(sparks)
	sparks.fly(to_local(party.get_active().global_position), to_local(heart_machine.global_position), spark_time)
	await sparks.arrived
	var light: Tween = heart_machine.light_up(light_time)
	cleared.emit()
	await light.finished
	var ending: Tween = create_tween()
	ending.tween_interval(finish_delay)
	ending.tween_property(fade, "color:a", 1.0, fade_time)
	ending.tween_callback(finished.emit)
