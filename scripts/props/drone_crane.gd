class_name DroneCrane
extends Node2D
## A drone that holds a GrapplePoint out over the open sky on a cable. It hangs
## still, so a swing is the same every time. It has no glowing rack: it isn't
## something to stand on. Its origin is the point.

@export var cable_length: float = 16.0
@export var cable_color: Color = Color(0.35, 0.45, 0.55)


func _draw() -> void:
	draw_rect(Rect2(-1, -cable_length, 2, cable_length), cable_color)
