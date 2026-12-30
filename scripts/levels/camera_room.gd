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
##
## Rooms side by side cover every height and leave the camera's top and
## bottom alone. For rooms on top of each other, turn on `stacked` and set
## the tops and bottoms too. Make each one screen high (270 px), and let the
## two camera ranges overlap so the ledge between them shows on both screens.
## Put the border (area_bottom of the upper room, area_top of the lower) at
## the ledge's surface.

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


## Something moves this room's camera range while she is in it, and the camera
## goes with it (see RisingDark). Needs `stacked` to move up or down.
@export var moves: bool = false
@export_group("Stacked")
@export var stacked: bool = false:
	set(value):
		stacked = value
		queue_redraw()
@export var area_top: int = 0:
	set(value):
		area_top = value
		queue_redraw()
@export var area_bottom: int = 270:
	set(value):
		area_bottom = value
		queue_redraw()
@export var camera_top: int = 0
@export var camera_bottom: int = 270


func contains_x(x: float) -> bool:
	return x >= area_left and x < area_right


func contains(point: Vector2) -> bool:
	return contains_x(point.x) and (not stacked or (point.y >= area_top and point.y < area_bottom))


func is_above(other: CameraRoom) -> bool:
	return stacked and other.stacked and area_bottom <= other.area_top


func _draw() -> void:
	# Editor-only outline of the area, so rooms are easy to line up.
	if not Engine.is_editor_hint():
		return
	var top: float = area_top if stacked else -40
	var height: float = area_bottom - area_top if stacked else 320
	draw_rect(Rect2(area_left - global_position.x, top - global_position.y, area_right - area_left, height), Color(0.3, 0.8, 1.0, 0.8), false, 1.0)
