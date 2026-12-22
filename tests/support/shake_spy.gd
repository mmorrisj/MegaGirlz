class_name ShakeSpy
extends Node
## Records every screen shake that is asked for. Add it to the room.
##
## The camera turns a shake into random jitter in whole pixels, which can
## come out as no movement at all, above all on a busy machine with few
## frames. So tests check how hard a shake was asked for, not the jitter.

var amounts: Array[float] = []


func _ready() -> void:
	add_to_group(ShakeCamera.GROUP)


## Called by ShakeCamera.shake(), like the camera's own method.
func add_trauma(amount: float) -> void:
	amounts.append(amount)


## The hardest shake so far; 0 when there was none.
func get_hardest() -> float:
	return amounts.max() if not amounts.is_empty() else 0.0
