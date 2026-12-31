class_name CargoRoom
extends Node2D
## One room of Sunset Harbor's cargo hall: a belt that drags her back to a
## press. Being caught costs 1 health and puts her back on the ledge at
## `start`, with everything in the room as it was at first.

@export var party: Party
@export var press: CargoPress
## Where she goes on after a miss: her middle, standing on the ledge.
@export var start: Marker2D
## Optional.
@export var chute: CrateChute
## What a try can use up: made anew for every try. Optional.
@export var obstacles: PackedScene

var _made: Node2D = null


func _ready() -> void:
	press.party = party
	press.caught.connect(_on_caught)
	if chute:
		chute.party = party
	party.team_respawned.connect(reset)
	reset()


func reset() -> void:
	if chute:
		chute.reset()
	if obstacles == null:
		return
	if _made:
		remove_child(_made)
		_made.queue_free()
	_made = obstacles.instantiate()
	add_child(_made)


## What this try is made of, or null.
func get_obstacles() -> Node2D:
	return _made


func _on_caught() -> void:
	party.fall_back_to(start.global_position)
	reset()
