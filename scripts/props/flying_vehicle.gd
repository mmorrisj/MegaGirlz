class_name FlyingVehicle
extends AnimatableBody2D
## A truck, car or drone in the sky with a flat rack on top to stand on. It
## hovers up and down where it is placed and carries whoever stands on it. The
## rack can be jumped up through. Its origin is the middle of the rack's top.

@export var rack_width: float = 208.0
## How far it hovers up and down from where it is placed.
@export var sway: float = 3.0
## Seconds up and down.
@export var period: float = 3.0
## Where in its sway it starts, from 0 to 1.
@export_range(0.0, 1.0) var phase: float = 0.0
## The glowing edge of the rack: what glows on top can be stood on.
@export var glow_color: Color = Color(0.4, 1.7, 1.6)

var _time: float = 0.0
var _start: Vector2 = Vector2.ZERO

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(rack_width, 6)
	_shape.shape = box
	_shape.position = Vector2(0, 3)
	_start = position
	_hover()


func _physics_process(delta: float) -> void:
	_time += delta
	_hover()


func _hover() -> void:
	# Whole pixels only, so it doesn't shimmer.
	position = (_start + Vector2(0, sway * sin((_time / period + phase) * TAU))).round()


func _draw() -> void:
	draw_rect(Rect2(-rack_width / 2.0, 0, rack_width, 1), glow_color)
