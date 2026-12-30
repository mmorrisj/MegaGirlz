class_name Avalanche
extends Node2D
## A race down a shaft with falling rock behind her. The screen follows her
## down, never up, so falling fast puts her ahead; the rock comes at a steady
## speed but is never more than `longest_lead` behind.
##
## It starts when she enters `room`: the way back is blocked, the ground
## rumbles, and `floor_piece` gives way under her. Leaving the shaft at its
## bottom ends it. Being put back in front of it starts it over, obstacles and
## all. A fall into a CaveIn puts her back on its ledge, and the rock gives her
## a little room again. It only moves the room; RoomCamera moves the camera (see also RisingDark, which
## goes up). Everything counts physics frames, so pausing stops it.

signal started
## The floor gives way and the rock starts to fall.
signal broke_loose
## The rock has reached the active sister. Repeats until she is taken away.
signal caught
## She got out at the bottom.
signal escaped
## The active sister fell into a CaveIn and belongs back at `to`.
signal fell(to: Vector2)

enum State { WAITING, RUMBLING, RUNNING, ESCAPED }

## The shaft (CameraRoom.moves must be on).
@export var room: CameraRoom
@export var room_camera: RoomCamera
@export var party: Party
@export var floor_piece: CrumblingFloor
## Shuts behind her as it starts.
@export var entry_door: RockDoor
## Shuts behind her once she is out.
@export var exit_door: RockDoor
@export var run_sign: CanvasLayer
@export var pebbles: CPUParticles2D
## Everything in the shaft that can be used up. Made anew for every try.
@export var obstacles: PackedScene
## Played again and again, louder as the rock comes closer.
@export var rumble: SfxPlayer

@export_group("Chase")
## Pixels per second. The one number that sets the difficulty.
@export var speed: float = 20.0
## Seconds of rumbling before the floor gives way.
@export var warning_time: float = 1.5
## The rock is never farther above her than this.
@export var longest_lead: float = 200.0
## After a fall into a cave-in the rock is at least this far above her.
@export var fall_lead: float = 180.0
## Where the rock starts, above the top of the screen.
@export var start_above: float = 40.0
## How long RUN! stays up after the floor gives way.
@export var sign_time: float = 1.2

@export_group("Screen")
## The room's camera_top at the bottom of the shaft.
@export var lowest_top: float = 1346.0
## She is kept this far below the top of the screen: more to see below.
@export var follow_below_top: float = 100.0
## How quickly the screen catches up with her, per second.
@export var follow_rate: float = 8.0

var _state: State = State.WAITING
var _elapsed: float = 0.0
var _start_top: float = 0.0
var _screen_height: float = 0.0
var _screen_top: float = 0.0
var _rock_y: float = 0.0
var _props: Node2D = null
var _rumble_left: float = 0.0


func _ready() -> void:
	# After the sisters have moved, before the camera reads the room.
	process_physics_priority = 5
	_start_top = room.camera_top
	_screen_height = room.camera_bottom - room.camera_top
	room_camera.room_entered.connect(_on_room_entered)
	_reset()


func is_running() -> bool:
	return _state == State.RUMBLING or _state == State.RUNNING


func has_escaped() -> bool:
	return _state == State.ESCAPED


## Seconds since she walked in.
func get_elapsed() -> float:
	return _elapsed


## The lower edge of the falling rock.
func get_rock_y() -> float:
	return _rock_y


func get_props() -> Node2D:
	return _props


func _renew_obstacles() -> void:
	if _props:
		remove_child(_props)
		_props.queue_free()
	_props = obstacles.instantiate()
	# Level with the sisters; only the rock is in front of them.
	_props.z_index = -z_index
	add_child(_props)
	for node in _props.get_children():
		if node is CaveIn:
			(node as CaveIn).fell_in.connect(_on_fell_in)


func _on_fell_in(to: Vector2) -> void:
	if _state != State.RUNNING:
		return
	_rock_y = minf(_rock_y, to.y - fall_lead)
	_move_screen(minf(_screen_top, to.y - follow_below_top))
	fell.emit(to)


func _on_room_entered(entered: CameraRoom) -> void:
	if entered == room:
		if _state == State.WAITING:
			_start()
	elif entered.area_left < room.area_left:
		# Back in front of the shaft.
		if _state != State.WAITING:
			_reset()
	elif is_running():
		_escape()


func _start() -> void:
	_state = State.RUMBLING
	_elapsed = 0.0
	entry_door.close()
	floor_piece.crumble(warning_time)
	run_sign.show()
	pebbles.emitting = true
	started.emit()


func _reset() -> void:
	_state = State.WAITING
	_move_screen(_start_top)
	_rock_y = _start_top - start_above
	entry_door.open()
	exit_door.open()
	floor_piece.restore()
	run_sign.hide()
	pebbles.emitting = false
	# Not in the middle of a physics step.
	_renew_obstacles.call_deferred()
	queue_redraw()


func _escape() -> void:
	_state = State.ESCAPED
	exit_door.close()
	run_sign.hide()
	pebbles.emitting = false
	queue_redraw()
	escaped.emit()


func _physics_process(delta: float) -> void:
	if not is_running():
		return
	_elapsed += delta
	# A light, steady tremble.
	if fmod(_elapsed, 0.4) < delta:
		ShakeCamera.shake(get_tree(), 0.35)
	_rumble(delta)
	if _state == State.RUMBLING:
		if _elapsed >= warning_time:
			_state = State.RUNNING
			ShakeCamera.shake(get_tree(), 0.7)
			broke_loose.emit()
		return
	run_sign.visible = _elapsed < warning_time + sign_time
	var sister: Sister = party.get_active()
	_rock_y += speed * delta
	if room.contains(sister.global_position):
		_follow(sister.global_position.y, delta)
		_rock_y = maxf(_rock_y, sister.global_position.y - longest_lead)
		if _rock_y > sister.global_position.y - 14.0:
			caught.emit()
	pebbles.global_position = Vector2((room.camera_left + room.camera_right) / 2.0, room.camera_top - 6.0)
	queue_redraw()


func _rumble(delta: float) -> void:
	_rumble_left -= delta
	if _rumble_left > 0.0:
		return
	_rumble_left = 0.45
	var lead: float = party.get_active().global_position.y - _rock_y
	rumble.volume_db = remap(clampf(lead, 20.0, longest_lead), 20.0, longest_lead, -1.0, -13.0)
	rumble.play()


func _follow(sister_y: float, delta: float) -> void:
	var target: float = clampf(sister_y - follow_below_top, _screen_top, lowest_top)
	_move_screen(lerpf(_screen_top, target, minf(follow_rate * delta, 1.0)))


func _move_screen(top: float) -> void:
	_screen_top = top
	room.camera_top = roundi(top)
	room.camera_bottom = roundi(top + _screen_height)


func _draw() -> void:
	if _state != State.RUNNING:
		return
	var left: float = room.camera_left
	var width: float = room.camera_right - room.camera_left
	var edge: float = _rock_y
	if edge < room.camera_top - 40.0:
		return
	var solid_top: float = room.camera_top - 40.0
	draw_rect(Rect2(left, solid_top, width, maxf(edge - 26.0 - solid_top, 0.0)), Boulders.DARK)
	# Heaps of stones, the lowest last. Each rolls and bounces in its own time.
	for row in range(5, -1, -1):
		var y: float = edge - 16.0 - row * 22.0
		if y < solid_top:
			continue
		for i in 21:
			var seed_value: float = i * 2.4 + row * 1.7
			var x: float = left + i * 24.0 + (12.0 if row % 2 else 0.0)
			var bounce: float = 5.0 * sin(_elapsed * 9.0 + seed_value) + 6.0 * sin(seed_value * 3.1)
			Boulders.draw(self, to_local(Vector2(x, y + bounce)), (i * 5 + row * 3) % 3)
