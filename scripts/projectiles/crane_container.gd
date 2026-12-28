class_name CraneContainer
extends Node2D
## A shipping container the harbor crane carries over and drops. While it is
## carried the crane moves it and it is harmless; once let go it falls
## straight down, hurts whoever is under it, and breaks on the deck.

signal landed

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")
## Half its height: its origin is its middle.
const HALF_HEIGHT: float = 16.0

@export var gravity: float = 900.0
@export_range(0.0, 1.0) var landing_shake: float = 0.4
@export var debris_color: Color = Color(0.9, 0.5, 1.8)

## Height of the deck it breaks on. Set by the crane.
var floor_y: float = 0.0

var _falling: bool = false
var _speed: float = 0.0

@onready var _hitbox: Hitbox = $Hitbox


func is_falling() -> bool:
	return _falling


func release() -> void:
	if _falling:
		return
	_falling = true
	_hitbox.set_deferred(&"monitoring", true)


func _physics_process(delta: float) -> void:
	if not _falling:
		return
	_speed += gravity * delta
	global_position.y += _speed * delta
	if global_position.y >= floor_y - HALF_HEIGHT:
		_break()


func _break() -> void:
	global_position.y = floor_y - HALF_HEIGHT
	ShakeCamera.shake(get_tree(), landing_shake)
	for x in [-10.0, 10.0]:
		var spark: CPUParticles2D = SPARK_SCENE.instantiate()
		spark.color = debris_color
		spark.amount = 12
		get_parent().add_child(spark)
		spark.global_position = global_position + Vector2(x, 4)
	landed.emit()
	queue_free()
