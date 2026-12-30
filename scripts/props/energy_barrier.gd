class_name EnergyBarrier
extends StaticBody2D
## A wall of light only Gigi's dash breaks. Once broken it stays off. Its
## origin is the middle of its foot.

signal broken
## Something else hit it.
signal resisted

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")
const WIDTH: float = 8.0
## Shimmer steps per second: slow, so it never flashes.
const SHIMMER_SPEED: float = 2.0

@export var height: float = 80.0

var _time: float = 0.0
var _step: int = 0

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _lock: AbilityLock = $Lock
@onready var _mark: SisterMark = $Mark


func _ready() -> void:
	var wall := RectangleShape2D.new()
	wall.size = Vector2(WIDTH, height)
	_shape.shape = wall
	_shape.position = Vector2(0, -height / 2.0)
	# Reaches out past the wall, which keeps other attacks' owners at a distance.
	var reach := RectangleShape2D.new()
	reach.size = Vector2(WIDTH + 8.0, height)
	var lock_shape: CollisionShape2D = $Lock/CollisionShape2D
	lock_shape.shape = reach
	lock_shape.position = _shape.position
	# At eye level.
	_mark.position = Vector2(0, -minf(height / 2.0, 56.0))
	_lock.opened.connect(_break)
	_lock.refused.connect(resisted.emit)


func is_solid() -> bool:
	return not _lock.is_open()


func _process(delta: float) -> void:
	_time += delta
	var step: int = int(_time * SHIMMER_SPEED) % 4
	if step != _step:
		_step = step
		queue_redraw()


func _break() -> void:
	_shape.set_deferred(&"disabled", true)
	hide()
	for y in range(8, int(height), 24):
		var spark: CPUParticles2D = SPARK_SCENE.instantiate()
		spark.color = _mark.color
		get_parent().add_child(spark)
		spark.global_position = global_position - Vector2(0, y)
	broken.emit()


func _draw() -> void:
	var glow: Color = _mark.color
	draw_rect(Rect2(-WIDTH / 2.0, -height, WIDTH, height), Color(glow.r, glow.g, glow.b, 0.22))
	for x: int in [-4, 3]:
		draw_rect(Rect2(x, -height, 1, height), glow)
	# Rungs that drift upward.
	for y in range(_step * 4, int(height), 16):
		draw_rect(Rect2(-3, -y - 1, 6, 1), glow * 0.7)
