extends Node2D
## Neon City, the third stage: streets at night, a tower to climb on neon signs,
## and rooftops, a run across the sky (see SkyRun) and the boss before a door;
## walking in clears the stage.
##
## A fall in the tower costs height, not health. Only up there are pits:
## falling in costs 1 health and puts her back at the last checkpoint.

## Emitted when the stage is over.
signal finished
## Emitted as she walks through the door.
signal cleared

@export var party: Party
@export var door: StageDoor
@export var music: MusicPlayer
@export var clear_banner: CanvasLayer
@export var room_camera: RoomCamera
@export var sky_runs: Array[SkyRun] = []
## How far below the current room's screen she has fallen out. The skyline is
## far above the streets, so one fixed height wouldn't do.
@export var fall_margin: float = 38.0
## Seconds between Stage clear and the stage finishing.
@export var finish_delay: float = 3.0


func _ready() -> void:
	clear_banner.hide()
	door.entered.connect(_on_door_entered)
	for run in sky_runs:
		run.caught.connect(party.fall_into_pit)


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
