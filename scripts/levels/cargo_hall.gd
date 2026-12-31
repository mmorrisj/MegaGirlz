class_name CargoHall
extends Node
## The end of Sunset Harbor's cargo hall: once she stands past `finish_x`, a
## horn sounds and every belt and press in its rooms stands still for good.

signal finished

@export var party: Party
@export var rooms: Array[CargoRoom] = []
@export var finish_x: float = 0.0

var _finished: bool = false


func is_finished() -> bool:
	return _finished


func _physics_process(_delta: float) -> void:
	var sister: Sister = party.get_active()
	if _finished or sister.global_position.x < finish_x or not sister.is_on_floor():
		return
	_finished = true
	for room in rooms:
		room.stand_still()
	finished.emit()
