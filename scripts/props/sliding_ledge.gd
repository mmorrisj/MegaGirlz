class_name SlidingLedge
extends AnimatableBody2D
## A ledge that glides to and fro and carries whoever stands on it. It can be
## jumped up through, so it never pins anyone. Its origin is the middle of its
## top edge.

@export var width: float = 48.0
## How far it goes from where it is placed.
@export var travel: Vector2 = Vector2(80, 0)
## Seconds there and back.
@export var period: float = 5.0
@export var plate_color: Color = Color(0.3, 0.24, 0.48)
@export var glow_color: Color = Color(0.7, 0.9, 1.8)

var _time: float = 0.0
var _start: Vector2 = Vector2.ZERO

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(width, 6)
	_shape.shape = box
	_shape.position = Vector2(0, 3)
	_start = position


func _physics_process(delta: float) -> void:
	_time += delta
	# Slows down at both ends. Whole pixels only, so it doesn't shimmer.
	position = (_start + travel * (0.5 - 0.5 * cos(_time * TAU / period))).round()


func _draw() -> void:
	draw_rect(Rect2(-width / 2.0, 0, width, 6), plate_color)
	draw_rect(Rect2(-width / 2.0, 0, width, 1), glow_color)
	# A thruster at each end.
	for x: float in [-width / 2.0 + 4.0, width / 2.0 - 10.0]:
		draw_rect(Rect2(x, 6, 6, 2), glow_color * 0.7)
