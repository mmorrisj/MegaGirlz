class_name PatrolBotVisual
extends Node2D
## Placeholder art for the patrol bot, drawn in code until real sprites
## exist: a dome body, a glowing eye, and two stepping legs. Faces right;
## the bot flips it with scale.x. Its origin is the body's center, 6 px
## above the feet.

@export var body_color: Color = Color(0.42, 0.47, 0.58)
@export var shade_color: Color = Color(0.25, 0.28, 0.36)
@export var outline_color: Color = Color(0.09, 0.09, 0.11)
## Above 1.0 so the eye glows with HDR glow.
@export var eye_color: Color = Color(2.4, 0.6, 0.35)
## Seconds per step while walking.
@export var step_time: float = 0.15

var walking: bool = true

var _step_timer: float = 0.0
var _step: int = 0


func _process(delta: float) -> void:
	if not walking:
		return
	_step_timer += delta
	if _step_timer >= step_time:
		_step_timer = 0.0
		_step = 1 - _step
		queue_redraw()


func _draw() -> void:
	# Legs first, so the body overlaps their tops. One leg is raised a pixel
	# on alternate steps.
	var lift_back: int = 1 if _step == 0 else 0
	var lift_front: int = 1 - lift_back
	_rect(-5, 1 - lift_back, 3, 5, outline_color)
	_rect(-4, 1 - lift_back, 1, 4, shade_color)
	_rect(2, 1 - lift_front, 3, 5, outline_color)
	_rect(3, 1 - lift_front, 1, 4, shade_color)
	# Dome body with an outline.
	_rect(-5, -7, 10, 1, outline_color)
	_rect(-7, -6, 14, 8, outline_color)
	_rect(-4, -6, 8, 1, body_color)
	_rect(-6, -5, 12, 5, body_color)
	_rect(-6, 0, 12, 1, shade_color)
	# Eye near the front.
	_rect(2, -4, 3, 2, outline_color)
	_rect(2, -4, 2, 2, eye_color)


func _rect(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)
