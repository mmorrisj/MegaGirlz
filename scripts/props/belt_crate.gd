class_name BeltCrate
extends AnimatableBody2D
## A crate that rides a ConveyorBelt. She can stand on it, and it carries her
## along like the belt does. Its origin is the middle of its foot. Made by a
## CrateChute.

var belt: ConveyorBelt = null

func _physics_process(delta: float) -> void:
	position.x += belt.get_speed() * delta
