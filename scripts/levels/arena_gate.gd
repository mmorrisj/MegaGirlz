class_name ArenaGate
extends StaticBody2D
## A glowing barrier that seals a boss room. Open, it neither blocks nor
## shows; closed, it is a solid wall on the world layer.

signal closed

@export var height: float = 96.0
## Above 1.0 so the bars glow with HDR glow.
@export var color: Color = Color(2.2, 0.8, 0.4)

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8, height)
	_shape.shape = rect
	_shape.position = Vector2(0, -height / 2.0)
	open()


func is_closed() -> bool:
	return not _shape.disabled


func close() -> void:
	_shape.set_deferred("disabled", false)
	show()
	closed.emit()


func open() -> void:
	_shape.set_deferred("disabled", true)
	hide()


func _draw() -> void:
	# Three bars with a brighter core, bottom at the node's origin.
	for x in [-3, 0, 3]:
		draw_rect(Rect2(x - 1, -height, 2, height), color * 0.6)
		draw_rect(Rect2(x, -height, 1, height), color)
