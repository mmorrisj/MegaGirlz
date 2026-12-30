class_name SparkFlight
extends Node2D
## The sisters' three sparks, one in each one's color, flying in curves from
## one place to another with a fading trail. Removes itself afterwards.

## They have reached the end.
signal arrived

const TRAIL: int = 14
## How far each spark swings out to the side, in pixels.
const SWINGS: Array[float] = [-70.0, 0.0, 70.0]

## Above 1.0 so they glow with HDR glow.
@export var colors: PackedColorArray = [Color(1.8, 0.54, 1.44), Color(0.36, 1.71, 1.8), Color(1.8, 1.15, 0.0)]

var _from: Vector2
var _to: Vector2
var _done: float = 0.0:
	set(value):
		_done = value
		queue_redraw()


## Both places are next to this node's origin.
func fly(from: Vector2, to: Vector2, seconds: float) -> void:
	_from = from
	_to = to
	var flight: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	flight.tween_property(self, "_done", 1.0, seconds).from(0.0).set_trans(Tween.TRANS_SINE)
	flight.tween_callback(arrived.emit)
	flight.tween_property(self, "modulate:a", 0.0, 0.25)
	flight.tween_callback(queue_free)


func get_spark(index: int, done: float) -> Vector2:
	var side: Vector2 = (_to - _from).normalized().orthogonal()
	return _from.lerp(_to, done) + side * SWINGS[index] * sin(PI * done)


func _draw() -> void:
	for index in colors.size():
		for i in range(TRAIL, -1, -1):
			var done: float = maxf(_done - i * 0.012, 0.0)
			var size: float = 6.0 if i == 0 else (4.0 if i < 6 else 2.0)
			var at: Vector2 = get_spark(index, done).round()
			draw_rect(Rect2(at - Vector2.ONE * size / 2.0, Vector2.ONE * size), Color(colors[index], 1.0 - float(i) / (TRAIL + 1)))
