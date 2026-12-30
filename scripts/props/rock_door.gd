class_name RockDoor
extends StaticBody2D
## Boulders that crash down and block a doorway. Open, it neither blocks nor
## shows. Origin on the floor, in the middle of the doorway.

signal closed

@export var height: float = 64.0
@export var width: float = 28.0
## Seconds the boulders take to land. The way is blocked at once.
@export var fall_time: float = 0.18
@export var shake: float = 0.6

var _fall: float = 1.0

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, height)
	_shape.shape = rect
	_shape.position = Vector2(0, -height / 2.0)
	open()


func is_closed() -> bool:
	return visible


func close() -> void:
	if is_closed():
		return
	_shape.set_deferred("disabled", false)
	show()
	_fall = 0.0
	ShakeCamera.shake(get_tree(), shake)
	closed.emit()


func open() -> void:
	_shape.set_deferred("disabled", true)
	hide()


func _physics_process(delta: float) -> void:
	if _fall < 1.0:
		_fall = minf(_fall + delta / fall_time, 1.0)
		queue_redraw()


func _draw() -> void:
	# Squared, so they speed up as they fall.
	var above: float = (1.0 - _fall * _fall) * height
	var rows: int = ceili(height / 16.0)
	for row in rows:
		var y: float = -8.0 - row * 16.0 - above
		var lean: float = 7.0 if row % 2 else -7.0
		draw_rect(Rect2(-width / 2.0, y - 8.0, width, 16), Boulders.DARK)
		Boulders.draw(self, Vector2(-lean, y), 2)
		Boulders.draw(self, Vector2(lean, y), 1)
