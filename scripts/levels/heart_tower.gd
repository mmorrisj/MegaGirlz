extends Node2D
## The Heart, the final stage: the inside of the title screen's skyscraper.
## A lobby, a room for each sister's moves, the timed climb, and Hush at the
## top. When her mask falls the Heart lights up again and the stage is won; the
## ending comes next (docs/superpowers/specs/2026-12-30-final-stage-design.md).

## Emitted when the stage is over.
signal finished
## Emitted when Stage clear shows.
signal cleared

@export var party: Party
@export var boss: Hush
## The silent Heart on the wall behind Hush.
@export var heart_machine: HeartMachine
@export var music: MusicPlayer
@export var clear_banner: CanvasLayer
@export var room_camera: RoomCamera
@export var rising_dark: RisingDark
## How far below the current room's screen she has fallen out.
@export var fall_margin: float = 38.0
## Seconds the Heart takes to light, and then until Stage clear.
@export var light_time: float = 1.6
@export var clear_delay: float = 0.8
## Seconds between Stage clear and the stage finishing.
@export var finish_delay: float = 3.0


func _ready() -> void:
	clear_banner.hide()
	boss.defeated.connect(_on_boss_defeated)
	boss.unmasked.connect(_on_boss_unmasked)
	rising_dark.caught.connect(party.fall_into_pit)


func _physics_process(_delta: float) -> void:
	if room_camera.has_fallen_out(fall_margin):
		party.fall_into_pit()


func _on_boss_defeated() -> void:
	music.fade_out(1.5)
	# Nothing may hurt them once she is beaten.
	for sister in party.members:
		sister.get_hurtbox().make_invulnerable(60.0)


func _on_boss_unmasked() -> void:
	var light: Tween = heart_machine.light_up(light_time)
	light.tween_interval(clear_delay)
	await light.finished
	clear_banner.show()
	cleared.emit()
	await get_tree().create_timer(finish_delay).timeout
	finished.emit()
