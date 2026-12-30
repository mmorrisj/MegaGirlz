class_name SlideDuct
extends StaticBody2D
## A shutter hanging too low to walk under: Evie slides through. Reaching the
## far side lifts it for good, so the way back is open to everyone. Its origin
## is the middle of its lower edge; the gap below it should be 32 px.

signal lifted

@export var size: Vector2 = Vector2(64, 16)
## Which end she comes out of: 1 right, -1 left.
@export var exit_side: int = 1
## A slab of cave rock instead of a metal shutter.
@export var rock: bool = false
@export var plate_color: Color = Color(0.2, 0.15, 0.32)
@export var edge_color: Color = Color(0.42, 0.34, 0.6)

var _lifted: bool = false

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _exit: Area2D = $Exit
@onready var _mark: SisterMark = $Mark


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = size
	_shape.shape = box
	_shape.position = Vector2(0, -size.y / 2.0)
	_mark.position = _shape.position
	_exit.position = Vector2(exit_side * (size.x / 2.0 + 14.0), 16)
	_exit.body_entered.connect(_on_exit_reached)


func is_lifted() -> bool:
	return _lifted


func _on_exit_reached(body: Node2D) -> void:
	if _lifted or not body is Sister:
		return
	_lifted = true
	_shape.set_deferred(&"disabled", true)
	hide()
	lifted.emit()


func _draw() -> void:
	var left: float = -size.x / 2.0
	if rock:
		CaveRock.draw(self, Rect2(left, -size.y, size.x, size.y))
	else:
		draw_rect(Rect2(left, -size.y, size.x, size.y), plate_color)
		for y in range(3, int(size.y), 4):
			draw_rect(Rect2(left, -y, size.x, 1), edge_color)
	# The lit edge shows how low it hangs.
	draw_rect(Rect2(left, -1, size.x, 1), _mark.color)
