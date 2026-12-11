extends Node2D
## Magic Cliffs stage: a horizontal scrolling section with parallax layers.
##
## Falling into a pit costs the active sister 1 health and puts her back at
## the last checkpoint (see Party).

@export var party: Party
## Below this height the sister has fallen out of the stage.
@export var fall_limit_y: float = 320.0


func _physics_process(_delta: float) -> void:
	if party.get_active().global_position.y > fall_limit_y:
		party.fall_into_pit()
