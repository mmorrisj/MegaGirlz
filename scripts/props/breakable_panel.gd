class_name BreakablePanel
extends StaticBody2D
## A piece of floor or ceiling one sister's move breaks: a hatch Gigi's rising
## slash bursts from below, or a cracked floor Lucy's smash goes through. Its
## origin is the middle of its top edge.

signal broken
## Something else hit it.
signal resisted

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")

@export var size: Vector2 = Vector2(32, 16)
## The attack that breaks it; see Hitbox.attack.
@export var breaks_for: StringName = &"smash"
@export var who: SisterMark.Who = SisterMark.Who.LUCY
## Drawn with cracks, or as a hatch with a seam.
@export var cracked: bool = true
@export var plate_color: Color = Color(0.2, 0.15, 0.32)
@export var edge_color: Color = Color(0.42, 0.34, 0.6)

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _lock: AbilityLock = $Lock
@onready var _mark: SisterMark = $Mark


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = size
	_shape.shape = box
	_shape.position = Vector2(0, size.y / 2.0)
	var lock_shape: CollisionShape2D = $Lock/CollisionShape2D
	lock_shape.shape = box
	lock_shape.position = _shape.position
	_mark.who = who
	_mark.position = Vector2(0, size.y / 2.0)
	_lock.opens_for = breaks_for
	_lock.opened.connect(_break)
	_lock.refused.connect(resisted.emit)


func is_solid() -> bool:
	return not _lock.is_open()


func _break() -> void:
	_shape.set_deferred(&"disabled", true)
	hide()
	for side: float in [-1.0, 1.0]:
		var spark: CPUParticles2D = SPARK_SCENE.instantiate()
		spark.color = _mark.color
		spark.amount = 14
		get_parent().add_child(spark)
		spark.global_position = global_position + Vector2(side * size.x / 4.0, size.y / 2.0)
	broken.emit()


func _draw() -> void:
	var left: float = -size.x / 2.0
	var glow: Color = _mark.color
	draw_rect(Rect2(left, 0, size.x, size.y), plate_color)
	draw_rect(Rect2(left, 0, size.x, 1), edge_color)
	draw_rect(Rect2(left, size.y - 1, size.x, 1), edge_color)
	if not cracked:
		# A bright rim and a seam down the middle.
		for x: float in [left, -left - 1.0]:
			draw_rect(Rect2(x, 0, 1, size.y), glow)
		draw_rect(Rect2(left, size.y - 1, size.x, 1), glow)
		return
	# Cracks run out from the middle to both ends.
	for side: float in [-1.0, 1.0]:
		var y: float = size.y / 2.0
		for step in range(6, int(size.x / 2.0), 2):
			y = clampf(y + (3.0 if step % 4 == 0 else -2.0), 2.0, size.y - 3.0)
			draw_rect(Rect2(side * step - 1.0, y, 2, 1), glow)
			draw_rect(Rect2(side * step - 1.0, y, 1, 3), glow * 0.7)
