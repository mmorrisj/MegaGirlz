extends Node2D
## Sunset Harbor, the second stage: a dock over dark water. For now it is a
## short stretch that ends at a door; walking in clears the stage.
##
## Falling in the water costs the active sister 1 health and puts her back at
## the last checkpoint (see Party).

## Emitted when the stage is over.
signal finished
## Emitted as she walks through the door.
signal cleared

@export var party: Party
@export var door: StageDoor
@export var music: MusicPlayer
@export var clear_banner: CanvasLayer
## Below this height she has sunk out of sight.
@export var fall_limit_y: float = 310.0
## Seconds between Stage clear and the stage finishing.
@export var finish_delay: float = 3.0


func _ready() -> void:
	clear_banner.hide()
	door.entered.connect(_on_door_entered)


func _physics_process(_delta: float) -> void:
	if party.get_active().global_position.y > fall_limit_y:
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
