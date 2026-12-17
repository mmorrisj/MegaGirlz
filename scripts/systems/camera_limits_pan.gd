class_name CameraLimitsPan
extends Node
## Moves a Camera2D's horizontal limits to new values without a jump.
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


func pan_to(left: int, right: int) -> void:
	if _tween:
		_tween.kill()
	var half_width: float = camera.get_viewport_rect().size.x / 2.0
	var center: float = camera.get_screen_center_position().x
	var view_left: int = roundi(center - half_width)
	var view_right: int = view_left + roundi(half_width * 2.0)
	camera.limit_left = view_left
	camera.limit_right = view_right
	_tween = create_tween().set_parallel(true)
	# On physics frames, so the pan pauses during hit-stop like everything
	# else and moves the view at most pan_speed / ticks-per-second per frame.
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	# Each limit at its own pace: one sliding far must not slow the other.
	_tween.tween_method(_set_left, view_left, left, absf(left - view_left) / pan_speed)
	_tween.tween_method(_set_right, view_right, right, absf(right - view_right) / pan_speed)
	_tween.finished.connect(finished.emit)


func _set_left(value: float) -> void:
	camera.limit_left = roundi(value)


func _set_right(value: float) -> void:
	camera.limit_right = roundi(value)
