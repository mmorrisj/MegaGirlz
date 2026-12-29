extends Node2D
## Neon City, the third stage: streets at night, then a tower to climb on neon
## signs, and a door on its roof; walking in clears the stage. (The skyline
## comes before the door later.)
##
## There are no pits: a fall in the tower costs height, not health.

## Emitted when the stage is over.
signal finished
## Emitted as she walks through the door.
signal cleared

@export var party: Party
@export var door: StageDoor
@export var music: MusicPlayer
@export var clear_banner: CanvasLayer
## Seconds between Stage clear and the stage finishing.
@export var finish_delay: float = 3.0


func _ready() -> void:
	clear_banner.hide()
	door.entered.connect(_on_door_entered)


func _on_door_entered() -> void:
	# Nothing may hurt her once the stage is won.
	for sister in party.members:
		sister.get_hurtbox().make_invulnerable(finish_delay + 1.0)
	music.fade_out(0.5)
	clear_banner.show()
	cleared.emit()
	await get_tree().create_timer(finish_delay).timeout
	finished.emit()
