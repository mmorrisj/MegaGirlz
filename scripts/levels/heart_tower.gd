extends Node2D
## The Heart, the final stage: the inside of the title screen's skyscraper.
## So far it is the lobby, a room for each sister's moves and the timed climb,
## up to a door that clears the stage; Hush and the ending come next
## (docs/superpowers/specs/2026-12-30-final-stage-design.md).

## Emitted when the stage is over.
signal finished
## Emitted as she walks through the door.
signal cleared

@export var party: Party
@export var door: StageDoor
@export var music: MusicPlayer
@export var clear_banner: CanvasLayer
@export var room_camera: RoomCamera
@export var rising_dark: RisingDark
## How far below the current room's screen she has fallen out.
@export var fall_margin: float = 38.0
## Seconds between Stage clear and the stage finishing.
@export var finish_delay: float = 3.0


func _ready() -> void:
	clear_banner.hide()
	door.entered.connect(_on_door_entered)
	rising_dark.caught.connect(party.fall_into_pit)


func _physics_process(_delta: float) -> void:
	if room_camera.has_fallen_out(fall_margin):
		party.fall_into_pit()


func _on_door_entered() -> void:
	# Nothing may hurt her once the stage is won.
	for sister in party.members:
		sister.get_hurtbox().make_invulnerable(finish_delay + 1.0)
	music.fade_out(0.5)
	clear_banner.show()
	cleared.emit()
	await get_tree().create_timer(finish_delay).timeout
	finished.emit()
