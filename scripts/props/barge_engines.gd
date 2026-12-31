class_name BargeEngines
extends Node2D
## A row of engines that glow under the sky run's barge. Its origin is the left
## end of the barge's underside.

@export var width: float = 416.0
@export var count: int = 5
@export var glow_color: Color = Color(0.4, 1.5, 1.8)

var _time: float = 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var spacing: float = width / count
	for i in count:
		var x: float = roundf(spacing * (i + 0.5))
		draw_rect(Rect2(x - 16, 0, 32, 5), Color(0.04, 0.15, 0.21))
		draw_rect(Rect2(x - 13, 5, 26, 2), Color(0.02, 0.05, 0.09))
		# Slow and slight, so it never flashes.
		var reach: float = roundf(7.0 + 2.0 * sin(_time * 3.0 + i * 1.9))
		draw_rect(Rect2(x - 10, 7, 20, reach), Color(glow_color, 0.35))
		draw_rect(Rect2(x - 6, 7, 12, reach - 3.0), glow_color)
