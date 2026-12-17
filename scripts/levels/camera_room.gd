@tool
class_name CameraRoom
extends Node2D
## One stretch of a level the camera keeps to, Mega Man style. A RoomCamera
## switches rooms when the active sister crosses from one into another.
##
## area_left/area_right: the x range the room covers (she is "in" it there).
## camera_left/camera_right: the camera limits while she is. A room exactly
## one screen wide (480 px) is a fixed screen; a wider one scrolls. The
## camera range may reach past the area, e.g. to show the doorway behind her.

@export var area_left: int = 0:
	set(value):
		area_left = value
		queue_redraw()
@export var area_right: int = 480:
	set(value):
		area_right = value
		queue_redraw()
@export var camera_left: int = 0:
	set(value):
		camera_left = value
		queue_redraw()
@export var camera_right: int = 480:
	set(value):
		camera_right = value
		queue_redraw()


func contains_x(x: float) -> bool:
	return x >= area_left and x < area_right


func _draw() -> void:
	# Editor-only outline of the area, so rooms are easy to line up.
	if not Engine.is_editor_hint():
		return
	draw_rect(Rect2(area_left - global_position.x, -40.0 - global_position.y, area_right - area_left, 320.0), Color(0.3, 0.8, 1.0, 0.8), false, 1.0)
