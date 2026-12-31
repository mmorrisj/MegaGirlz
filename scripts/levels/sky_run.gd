class_name SkyRun
extends Node2D
## One leg of the run across the sky: the screen moves right by itself, over
## vehicles with nothing below them. It never waits, and once she is well ahead
## it keeps up with her, so she never runs into its right edge. Its left edge
## glows red as she nears it; behind it she is caught.
##
## It starts when she enters `room` and ends when she stands past `finish_x`.
## Being put back in front of it starts it over, vehicles and all. It only moves
## the room; RoomCamera moves the camera (see also RisingDark and Avalanche).
## Everything counts physics frames, so pausing stops it.

signal started
## She is behind the screen. Repeats until she is taken away.
signal caught
## She stands on the far side.
signal escaped
## It is over, one way or the other.
signal stopped
## The left edge starts to glow behind her (its alarm plays then).
signal warned

enum State { WAITING, RUNNING, ESCAPED }

## The room this leg crosses (CameraRoom.moves must be on). Its camera range is
## one screen wide, where the leg starts.
@export var room: CameraRoom
@export var room_camera: RoomCamera
@export var party: Party
## Shuts behind her as it starts.
@export var entry_gate: ArenaGate
## Shuts behind her once she is across.
@export var exit_gate: ArenaGate
@export var run_sign: CanvasLayer
## The vehicles. Made anew for every try, so each starts the same.
@export var vehicles: PackedScene

@export_group("Run")
## Pixels per second. The one number that sets the difficulty.
@export var speed: float = 90.0
## Seconds before the screen starts to move.
@export var start_delay: float = 1.5
## She keeps no more than this much of the screen behind her.
@export_range(0.0, 1.0) var furthest_ahead: float = 0.66
## The left edge of the screen at the end of the leg.
@export var last_left: float = 1000.0
## Standing past this ends it.
@export var finish_x: float = 1100.0
## How fast the screen covers what is left once she is across.
@export var catch_up_speed: float = 180.0

@export_group("Look")
## The edge starts to glow when she is this close to it.
@export var warn_distance: float = 72.0
@export var edge_color: Color = Color(2.2, 0.35, 0.4)
## At least this many seconds between two alarms.
@export var warn_gap: float = 1.2

var _state: State = State.WAITING
var _elapsed: float = 0.0
var _start_left: float = 0.0
var _screen_width: float = 0.0
var _left: float = 0.0
var _props: Node2D = null
var _in_danger: bool = false
var _warned_at: float = -INF


func _ready() -> void:
	# After the sisters have moved, before the camera reads the room.
	process_physics_priority = 5
	_start_left = room.camera_left
	_screen_width = room.camera_right - room.camera_left
	room_camera.room_entered.connect(_on_room_entered)
	_reset()


func is_running() -> bool:
	return _state == State.RUNNING


func has_escaped() -> bool:
	return _state == State.ESCAPED


## Seconds since she walked in.
func get_elapsed() -> float:
	return _elapsed


## How far she is from being caught, in seconds at the screen's own speed.
func get_spare_time() -> float:
	return (party.get_active().global_position.x - _left) / speed


func get_vehicles() -> Node2D:
	return _props


func _on_room_entered(entered: CameraRoom) -> void:
	if entered == room:
		if _state == State.WAITING:
			_start()
	elif _state != State.WAITING and entered.area_left < room.area_left:
		# Back in front of it. Going on from its end leaves it as it is.
		_reset()


func _start() -> void:
	_state = State.RUNNING
	_elapsed = 0.0
	_in_danger = false
	_warned_at = -INF
	entry_gate.close()
	run_sign.show()
	started.emit()


func _reset() -> void:
	var was_running: bool = is_running()
	_state = State.WAITING
	_move_screen(_start_left)
	entry_gate.open()
	exit_gate.open()
	run_sign.hide()
	# Not in the middle of a physics step.
	_renew_vehicles.call_deferred()
	queue_redraw()
	if was_running:
		stopped.emit()


func _renew_vehicles() -> void:
	if _props:
		remove_child(_props)
		_props.queue_free()
	_props = vehicles.instantiate()
	# Level with the sisters; only the glow is in front of them.
	_props.z_index = -z_index
	add_child(_props)


func _physics_process(delta: float) -> void:
	match _state:
		State.RUNNING:
			_run(delta)
		State.ESCAPED:
			_move_screen(move_toward(_left, last_left, catch_up_speed * delta))


func _run(delta: float) -> void:
	_elapsed += delta
	run_sign.visible = _elapsed < start_delay
	queue_redraw()
	var sister: Sister = party.get_active()
	var x: float = sister.global_position.x
	if not room.contains_x(x):
		return
	var left: float = _left
	if _elapsed > start_delay:
		left += speed * delta
	_move_screen(minf(maxf(left, x - _screen_width * furthest_ahead), last_left))
	_warn()
	if x > finish_x and sister.is_on_floor():
		_escape()
	elif x < _left - 6.0:
		caught.emit()


func _escape() -> void:
	_state = State.ESCAPED
	exit_gate.close()
	run_sign.hide()
	queue_redraw()
	stopped.emit()
	escaped.emit()


## From 0, far enough, to 1, at the left edge.
func _get_danger() -> float:
	if not is_running() or _elapsed < start_delay:
		return 0.0
	return 1.0 - clampf((party.get_active().global_position.x - _left) / warn_distance, 0.0, 1.0)


func _warn() -> void:
	var in_danger: bool = _get_danger() > 0.0
	if in_danger and not _in_danger and _elapsed - _warned_at >= warn_gap:
		_warned_at = _elapsed
		warned.emit()
	_in_danger = in_danger


func _move_screen(left: float) -> void:
	_left = left
	room.camera_left = roundi(left)
	room.camera_right = roundi(left + _screen_width)


func _draw() -> void:
	var danger: float = _get_danger()
	if danger <= 0.0:
		return
	# Bands that fade out toward the middle, brighter the closer she is.
	for band in 6:
		var color := Color(edge_color, danger * (1.0 - band / 6.0) * 0.8)
		draw_rect(Rect2(room.camera_left + band * 4, room.camera_top, 4, room.camera_bottom - room.camera_top), color)
