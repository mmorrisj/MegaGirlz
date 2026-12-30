class_name StarSwitch
extends Node2D
## A switch only Evie's shuriken sets off. It holds `gate` shut until then.
## Where it hangs decides the throw it takes, e.g. set into a wall's upper
## corner, only a diagonal one reaches it.

signal switched
## Something else hit it.
signal resisted

@export var gate: ArenaGate
@export var size: Vector2 = Vector2(16, 28)
@export var housing_color: Color = Color(0.2, 0.15, 0.32)

@onready var _lock: AbilityLock = $Lock
@onready var _mark: SisterMark = $Mark


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = size
	($Lock/CollisionShape2D as CollisionShape2D).shape = box
	_lock.opened.connect(_on_opened)
	_lock.refused.connect(resisted.emit)
	# The gate opens itself as it gets ready, which may be after this.
	gate.close.call_deferred()


func is_on() -> bool:
	return _lock.is_open()


func _on_opened() -> void:
	gate.open()
	_mark.modulate = Color(0.4, 0.4, 0.4)
	queue_redraw()
	switched.emit()


func _draw() -> void:
	var box := Rect2(-size / 2.0, size)
	draw_rect(box, housing_color)
	var rim: Color = _mark.color if not is_on() else housing_color.lightened(0.3)
	draw_rect(Rect2(box.position, Vector2(1, size.y)), rim)
	draw_rect(Rect2(box.position + Vector2(0, size.y - 1), Vector2(size.x, 1)), rim)
	draw_rect(Rect2(box.position, Vector2(size.x, 1)), rim)
