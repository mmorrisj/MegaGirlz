class_name CameraLimitsPan
extends Node
## Moves a Camera2D's limits to new values without a jump.
##
## Setting limits directly snaps the view when the camera is outside them
## (locking a boss room) or far from where it would now sit (unlocking it).
## Instead, the limits first close in on exactly what is on screen, so
## nothing moves, then slide to their targets at pan_speed. Limits are
## whole numbers, so the view stays on whole pixels the whole way.

signal finished

@export var camera: Camera2D
## Pixels per second the limits slide at.
@export var pan_speed: float = 360.0

var _tween: Tween


func is_panning() -> bool:
	return _tween != null and _tween.is_running()


## Top and bottom move only if they are to change.
func pan_to(left: int, right: int, top: int, bottom: int) -> void:
	if _tween:
		_tween.kill()
	var screen: Vector2 = camera.get_viewport_rect().size
	var corner: Vector2 = camera.get_screen_center_position() - screen / 2.0
	var view_left: int = roundi(corner.x)
	var view_right: int = view_left + roundi(screen.x)
	camera.limit_left = view_left
	camera.limit_right = view_right
	_tween = create_tween().set_parallel(true)
	# On physics frames, so the pan pauses during hit-stop like everything
	# else and moves the view at most pan_speed / ticks-per-second per frame.
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	# Each limit at its own pace: one sliding far must not slow the other.
	_tween.tween_method(_set_left, view_left, left, absf(left - view_left) / pan_speed)
	_tween.tween_method(_set_right, view_right, right, absf(right - view_right) / pan_speed)
	if top != camera.limit_top or bottom != camera.limit_bottom:
		var view_top: int = roundi(corner.y)
		var view_bottom: int = view_top + roundi(screen.y)
		camera.limit_top = view_top
		camera.limit_bottom = view_bottom
		_tween.tween_method(_set_top, view_top, top, absf(top - view_top) / pan_speed)
		_tween.tween_method(_set_bottom, view_bottom, bottom, absf(bottom - view_bottom) / pan_speed)
	_tween.finished.connect(finished.emit)


func _set_left(value: float) -> void:
	camera.limit_left = roundi(value)


func _set_right(value: float) -> void:
	camera.limit_right = roundi(value)


func _set_top(value: float) -> void:
	camera.limit_top = roundi(value)


func _set_bottom(value: float) -> void:
	camera.limit_bottom = roundi(value)
