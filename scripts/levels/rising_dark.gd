class_name RisingDark
extends Node2D
## The timed climb: the tower's lights go out from below, and the screen climbs
## a shaft at a steady pace with the dark at its bottom edge. A countdown at the
## top shows the same clock.
##
## It starts when she enters `room` and starts over, obstacles and all, each
## time she is put back to where she came in. It only moves the room; RoomCamera moves the
## camera. Everything counts physics frames, so pausing stops the clock.

signal started
## The dark has reached the active sister. Repeats until she is taken away.
signal caught
## She stands on the top floor.
signal escaped
## A pair of lamps went out.
signal light_went_out

enum State { WAITING, CLIMBING, ESCAPED }

## The room that climbs (CameraRoom.moves must be on).
@export var room: CameraRoom
@export var room_camera: RoomCamera
@export var party: Party
## Shuts behind her while the climb is on.
@export var gate: ArenaGate
## Everything in the shaft that can be used up or moves. Made anew for every
## try, so each starts the same.
@export var obstacles: PackedScene
@export var countdown: CanvasLayer
@export var label: PixelLabel

@export_group("Climb")
## Pixels per second. The one number that sets the difficulty.
@export var speed: float = 24.0
## Seconds before the screen starts to move.
@export var start_delay: float = 2.5
## How far the screen climbs in all.
@export var climb_height: float = 1200.0
## The surface of the floor that ends it.
@export var top_floor_y: float = -992.0
## How much of the bottom of the screen the dark covers.
@export var dark_depth: float = 20.0
## How fast the screen covers what is left once she is up.
@export var catch_up_speed: float = 180.0

@export_group("Look")
@export var dark_color: Color = Color(0.015, 0.005, 0.04)
@export var edge_color: Color = Color(1.1, 0.4, 1.9)
@export var lamp_color: Color = Color(1.7, 1.3, 0.6)
@export var lamp_spacing: float = 96.0
@export var number_color: Color = Color(1.5, 1.4, 1.9)
## The number for the last ten seconds.
@export var hurry_color: Color = Color(2.2, 0.6, 0.7)

var _state: State = State.WAITING
var _elapsed: float = 0.0
var _start_top: float = 0.0
var _screen_height: float = 0.0
## How far the screen has climbed.
var _climbed: float = 0.0
var _lamps_out: int = 0
var _props: Node = null


func _ready() -> void:
	# After the sisters have moved, before the camera reads the room.
	process_physics_priority = 5
	_start_top = room.camera_top
	_screen_height = room.camera_bottom - room.camera_top
	room_camera.room_entered.connect(_on_room_entered)
	_reset()


func is_climbing() -> bool:
	return _state == State.CLIMBING


func has_escaped() -> bool:
	return _state == State.ESCAPED


## Seconds since the climb started.
func get_elapsed() -> float:
	return _elapsed


## Where the dark's edge is now.
func get_dark_y() -> float:
	return _start_top + _screen_height - dark_depth - speed * maxf(_elapsed - start_delay, 0.0)


## Seconds until the dark reaches the top floor.
func get_time_left() -> float:
	return maxf((get_dark_y() - top_floor_y) / speed, 0.0)


func _on_room_entered(entered: CameraRoom) -> void:
	if entered != room:
		# Back below the shaft. Going on from the top leaves it as it is.
		if _state != State.WAITING and entered.area_left < room.area_left:
			_reset()
	elif _state == State.WAITING:
		_state = State.CLIMBING
		gate.close()
		countdown.show()
		started.emit()


func _reset() -> void:
	_state = State.WAITING
	_elapsed = 0.0
	_lamps_out = 0
	_move_screen(0.0)
	gate.open()
	countdown.hide()
	# Not in the middle of a physics step.
	_renew_obstacles.call_deferred()
	queue_redraw()


func _renew_obstacles() -> void:
	if _props:
		remove_child(_props)
		_props.queue_free()
	_props = obstacles.instantiate()
	add_child(_props)


func _physics_process(delta: float) -> void:
	match _state:
		State.CLIMBING:
			_climb(delta)
		State.ESCAPED:
			_move_screen(move_toward(_climbed, climb_height, catch_up_speed * delta))


func _climb(delta: float) -> void:
	_elapsed += delta
	_move_screen(minf(speed * maxf(_elapsed - start_delay, 0.0), climb_height))
	var lamps: int = _count_lamps_out()
	if lamps > _lamps_out:
		_lamps_out = lamps
		light_went_out.emit()
	_update_countdown()
	queue_redraw()
	var sister: Sister = party.get_active()
	if not room.contains(sister.global_position):
		return
	_keep_on_screen(sister)
	if sister.is_on_floor() and sister.global_position.y < top_floor_y:
		_escape()
	elif sister.global_position.y > get_dark_y():
		caught.emit()


func _move_screen(climbed: float) -> void:
	_climbed = climbed
	room.camera_top = roundi(_start_top - climbed)
	room.camera_bottom = roundi(_start_top + _screen_height - climbed)


## She can't get ahead of the screen, where she would see nothing.
func _keep_on_screen(sister: Sister) -> void:
	var highest: float = room.camera_top + 10.0
	if sister.global_position.y < highest:
		sister.global_position.y = highest
		sister.velocity.y = maxf(sister.velocity.y, 0.0)


func _escape() -> void:
	_state = State.ESCAPED
	countdown.hide()
	queue_redraw()
	escaped.emit()


func _update_countdown() -> void:
	if _elapsed < start_delay:
		label.text = "CLIMB!"
		label.color = number_color
		return
	label.text = str(ceili(get_time_left()))
	label.color = hurry_color if get_time_left() <= 10.0 else number_color


## Lamps go out a little before the dark gets to them.
func _count_lamps_out() -> int:
	return maxi(int((_start_top + _screen_height - (get_dark_y() - 48.0)) / lamp_spacing), 0)


func _draw() -> void:
	var left: float = room.camera_left
	var width: float = room.camera_right - room.camera_left
	var bottom: float = _start_top + _screen_height
	for i in int((bottom - top_floor_y) / lamp_spacing):
		var y: float = bottom - (i + 1) * lamp_spacing
		var is_lit: bool = i >= _lamps_out or _state == State.ESCAPED
		for x: float in [left + 18.0, left + width - 21.0]:
			draw_rect(Rect2(x - 1, y - 1, 5, 16), Color(0.05, 0.04, 0.1))
			draw_rect(Rect2(x, y, 3, 14), lamp_color if is_lit else Color(0.16, 0.13, 0.26))
	if _state != State.CLIMBING:
		return
	var edge: float = roundf(get_dark_y())
	# Wisps that lap at its edge, in steps of 8 px.
	for column in int(width / 8.0):
		var x: float = left + column * 8.0
		var reach: float = roundf(5.0 + 4.0 * sin(column * 0.9 + _elapsed * 1.7) + 2.0 * sin(column * 2.3 - _elapsed * 1.1))
		draw_rect(Rect2(x, edge - reach - 10.0, 8, 10), Color(dark_color, 0.45))
		draw_rect(Rect2(x, edge - reach, 8, reach + 1.0), dark_color)
		draw_rect(Rect2(x, edge - reach, 8, 1), edge_color)
	draw_rect(Rect2(left, edge, width, _screen_height), dark_color)
