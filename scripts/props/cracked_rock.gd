class_name CrackedRock
extends StaticBody2D
## A wall of cracked rock that only the cannon arm breaks, for good. Every
## other attack bounces off. Its origin is the middle of its top edge.
##
## Nothing the player needs may be behind it, since she can come without a
## cannon.

signal broken
## Something else hit it.
signal resisted

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")
const ROCK: Texture2D = preload("res://assets/tiles/magic_cliffs/cave.png")
## The speckled rock in that picture.
const ROCK_AT: Vector2 = Vector2(4, 16)
const SIZE: Vector2 = Vector2(32, 48)
## Each crack as points from the rock's top-left corner.
const CRACKS: Array[Array] = [
	[Vector2(14, 0), Vector2(17, 8), Vector2(13, 15), Vector2(18, 24), Vector2(15, 33), Vector2(20, 41), Vector2(18, 48)],
	[Vector2(18, 24), Vector2(25, 20), Vector2(32, 23)],
	[Vector2(13, 15), Vector2(6, 19), Vector2(0, 17)],
	[Vector2(15, 33), Vector2(8, 36), Vector2(4, 43)],
]

## Lighter than the rock around it, so it reads as a thing of its own.
@export var tint: Color = Color(1.9, 1.75, 1.5)
## The gadgets' color, seeping out of the cracks: a hint at what opens it.
@export var crack_color: Color = Color(0.3, 1.5, 0.85)
@export var break_stop_time: float = 0.1
@export_range(0.0, 1.0) var break_shake: float = 0.5

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _lock: AbilityLock = $Lock


func _ready() -> void:
	_lock.opened.connect(_break)
	_lock.refused.connect(resisted.emit)


func is_solid() -> bool:
	return not _lock.is_open()


func _break() -> void:
	_shape.set_deferred(&"disabled", true)
	hide()
	for i in 3:
		var debris: CPUParticles2D = SPARK_SCENE.instantiate()
		debris.color = Color(0.45, 0.62, 0.6) if i < 2 else crack_color
		debris.amount = 14
		get_parent().add_child(debris)
		debris.global_position = global_position + Vector2(0, SIZE.y * (i + 0.5) / 3.0)
	HitStop.freeze(get_tree(), break_stop_time)
	ShakeCamera.shake(get_tree(), break_shake)
	broken.emit()


func _draw() -> void:
	var corner := Vector2(-SIZE.x / 2.0, 0)
	draw_texture_rect_region(ROCK, Rect2(corner, SIZE), Rect2(ROCK_AT, SIZE), tint)
	for crack in CRACKS:
		for i in crack.size() - 1:
			var from: Vector2 = crack[i]
			var to: Vector2 = crack[i + 1]
			var steps: int = int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
			for step in steps:
				var at: Vector2 = from.lerp(to, float(step) / steps).floor()
				draw_rect(Rect2(corner + at + Vector2(1, 0), Vector2.ONE), Color(0.04, 0.08, 0.09))
				draw_rect(Rect2(corner + at, Vector2.ONE), crack_color)
