class_name HealthPickup
extends Area2D
## A floating heart that restores health to the active sister who touches
## it. At full health she leaves it where it is, so it isn't wasted; it keeps
## checking, so she collects it if she's hurt while still standing on it.
## Drawn in code (placeholder art), bobbing and glowing.

signal collected(sister: Sister)

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")

## Pixels of a 7x6 heart, centered on the pickup.
const HEART: Array[String] = [
	".XX.XX.",
	"XXXXXXX",
	"XXXXXXX",
	".XXXXX.",
	"..XXX..",
	"...X...",
]

@export var amount: int = 1
## Above 1.0 so the heart glows with HDR glow.
@export var color: Color = Color(2.2, 0.5, 0.8)
@export var bob_height: float = 1.5
## Bobs per second.
@export var bob_speed: float = 0.8

var _time: float = 0.0
var _bob: int = 0


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		var sister := body as Sister
		if sister and sister.get_health().heal(amount) > 0:
			_collect(sister)
			return


func _process(delta: float) -> void:
	_time += delta
	# Whole pixels only, so the pixel art doesn't shimmer.
	var bob: int = roundi(sin(_time * TAU * bob_speed) * bob_height)
	if bob != _bob:
		_bob = bob
		queue_redraw()


func _collect(sister: Sister) -> void:
	var spark: CPUParticles2D = SPARK_SCENE.instantiate()
	spark.color = color
	spark.amount = 10
	get_parent().add_child(spark)
	spark.global_position = global_position
	collected.emit(sister)
	queue_free()


func _draw() -> void:
	var top_left := Vector2(-3, -3 + _bob)
	for y in HEART.size():
		for x in HEART[y].length():
			if HEART[y][x] == "X":
				draw_rect(Rect2(top_left + Vector2(x, y), Vector2.ONE), color)
	# A small highlight.
	draw_rect(Rect2(top_left + Vector2(1, 1), Vector2.ONE), Color(3.0, 2.6, 2.8))
