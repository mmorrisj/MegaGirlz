class_name GrapplePoint
extends Node2D
## A spot Lucy's rope can catch. Place it in open air: the rope needs a clear
## line to it. Found through a group, so levels need no wiring.

const GROUP: StringName = &"grapple_points"

## Above 1.0 so the point glows with HDR glow.
@export var color: Color = Color(1.8, 1.5, 0.7)

## Pixels of a small 5x5 ring around the point's position.
const RING: Array[Vector2] = [
	Vector2(-1, -2), Vector2(0, -2), Vector2(1, -2),
	Vector2(-2, -1), Vector2(2, -1),
	Vector2(-2, 0), Vector2(2, 0),
	Vector2(-2, 1), Vector2(2, 1),
	Vector2(-1, 2), Vector2(0, 2), Vector2(1, 2),
]


func _ready() -> void:
	add_to_group(GROUP)


func _draw() -> void:
	for pixel in RING:
		draw_rect(Rect2(pixel, Vector2.ONE), color)
	draw_rect(Rect2(Vector2.ZERO, Vector2.ONE), color * 0.6)
