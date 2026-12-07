class_name GrapplePoint
extends Node2D
## A spot Lucy's rope can catch. Place it in open air: the rope needs a clear
## line to it. Found through a group, so levels need no wiring.
##
## Glows brighter, with an outer ring and a pulse, while Lucy could catch it
## right now, so players can see when the ability button will work.

const GROUP: StringName = &"grapple_points"

## Pixels of a small 5x5 ring around the point's position.
const RING: Array[Vector2] = [
	Vector2(-1, -2), Vector2(0, -2), Vector2(1, -2),
	Vector2(-2, -1), Vector2(2, -1),
	Vector2(-2, 0), Vector2(2, 0),
	Vector2(-2, 1), Vector2(2, 1),
	Vector2(-1, 2), Vector2(0, 2), Vector2(1, 2),
]
## Extra pixels of a wider ring, drawn only while highlighted.
const OUTER_RING: Array[Vector2] = [
	Vector2(-1, -4), Vector2(0, -4), Vector2(1, -4),
	Vector2(-3, -3), Vector2(3, -3),
	Vector2(-4, -1), Vector2(4, -1),
	Vector2(-4, 0), Vector2(4, 0),
	Vector2(-4, 1), Vector2(4, 1),
	Vector2(-3, 3), Vector2(3, 3),
	Vector2(-1, 4), Vector2(0, 4), Vector2(1, 4),
]

## Above 1.0 so the point glows with HDR glow.
@export var color: Color = Color(1.8, 1.5, 0.7)
## Color while Lucy could catch it.
@export var highlight_color: Color = Color(3.0, 2.5, 1.1)
## Pulses per second while highlighted.
@export var pulse_speed: float = 3.0

var _highlighted: bool = false
var _pulse_time: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	set_process(false)


func is_highlighted() -> bool:
	return _highlighted


func set_highlighted(highlighted: bool) -> void:
	if highlighted == _highlighted:
		return
	_highlighted = highlighted
	_pulse_time = 0.0
	set_process(highlighted)
	self_modulate = Color.WHITE
	queue_redraw()


func _process(delta: float) -> void:
	_pulse_time += delta
	var pulse: float = 0.85 + 0.15 * sin(_pulse_time * TAU * pulse_speed)
	self_modulate = Color(pulse, pulse, pulse)


func _draw() -> void:
	var ring_color: Color = highlight_color if _highlighted else color
	for pixel in RING:
		draw_rect(Rect2(pixel, Vector2.ONE), ring_color)
	draw_rect(Rect2(Vector2.ZERO, Vector2.ONE), ring_color * 0.6)
	if _highlighted:
		for pixel in OUTER_RING:
			draw_rect(Rect2(pixel, Vector2.ONE), ring_color * 0.7)
