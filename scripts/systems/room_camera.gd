class_name RoomCamera
extends Node
## Keeps the camera inside the room the active sister is in (its CameraRoom
## children), with Mega Man style transitions between rooms.
##
## Walking across a room boundary freezes the game (SceneTree.paused), pans
## the camera to the new room, walks her a few pixels in so she is clear of
## the doorway, then unfreezes. A jump across rooms in one frame (a respawn
## or a return from a pit) is a teleport: the camera cuts to the new room.
##
## Stacked rooms scroll up and down the same way, without the walk. Dropping
## into the room below switches at once; going up switches when she lands, so
## a jump that falls short never flips the screen back and forth.
##
## This node, its CameraLimitsPan child and the camera keep running while
## the game is paused (process_mode ALWAYS), so the transition can play.

signal room_entered(room: CameraRoom)

@export var camera: Camera2D
@export var party: Party
## How far she walks into the new room during the transition.
@export var walk_in: float = 40.0
## Moving farther than this in one physics frame counts as a teleport.
@export var teleport_distance: float = 32.0

var current_room: CameraRoom = null

var _transitioning: bool = false
var _last_position: Vector2 = Vector2.ZERO
## The camera's own top and bottom limits, for rooms that aren't stacked.
var _own_top: int = 0
var _own_bottom: int = 0

@onready var _pan: CameraLimitsPan = $CameraPan


func _ready() -> void:
	# After a moving room has moved.
	process_physics_priority = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pan.process_mode = Node.PROCESS_MODE_ALWAYS
	_pan.camera = camera
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	_own_top = camera.limit_top
	_own_bottom = camera.limit_bottom
	# After the party has picked who is on stage.
	_start.call_deferred()


func is_transitioning() -> bool:
	return _transitioning


## True once the active sister is more than `margin` below what the camera can
## show in this room. Not while she is in another room the camera is about to
## switch to, e.g. right after a respawn far below.
func has_fallen_out(margin: float) -> bool:
	if current_room == null or _transitioning:
		return false
	var at: Vector2 = party.get_active().global_position
	var room: CameraRoom = _room_at(at)
	if room and room != current_room:
		return false
	return at.y > _bottom_of(current_room) + margin


func _start() -> void:
	_last_position = party.get_active().global_position
	var room: CameraRoom = _room_at(_last_position)
	if room:
		_cut_to(room)


func _physics_process(_delta: float) -> void:
	if _transitioning or get_tree().paused:
		return
	var sister: Sister = party.get_active()
	var at: Vector2 = sister.global_position
	var moved: float = at.distance_to(_last_position)
	_last_position = at
	if current_room and current_room.contains(at):
		if current_room.moves:
			_apply_limits(current_room)
		return
	var room: CameraRoom = _room_at(at)
	if room == null or room == current_room:
		return
	if moved > teleport_distance or current_room == null:
		_cut_to(room)
	elif not room.is_above(current_room) or sister.is_on_floor():
		_transition_to(room, sister)


func _room_at(point: Vector2) -> CameraRoom:
	for child in get_children():
		var room := child as CameraRoom
		if room and room.contains(point):
			return room
	return null


func _cut_to(room: CameraRoom) -> void:
	current_room = room
	_apply_limits(room)
	room_entered.emit(room)


func _apply_limits(room: CameraRoom) -> void:
	camera.limit_left = room.camera_left
	camera.limit_right = room.camera_right
	camera.limit_top = _top_of(room)
	camera.limit_bottom = _bottom_of(room)


func _transition_to(room: CameraRoom, sister: Sister) -> void:
	_transitioning = true
	var sideways: bool = not current_room.contains_x(sister.global_position.x)
	current_room = room
	get_tree().paused = true
	_pan.pan_to(room.camera_left, room.camera_right, _top_of(room), _bottom_of(room))
	var walk: Tween = _walk_in(room, sister) if sideways else null
	if _pan.is_panning():
		await _pan.finished
	if walk and walk.is_running():
		await walk.finished
	_last_position = sister.global_position
	get_tree().paused = false
	_transitioning = false
	room_entered.emit(room)


## Walks her in through whichever edge of the new room she is nearer.
func _walk_in(room: CameraRoom, sister: Sister) -> Tween:
	var x: float = sister.global_position.x
	var direction: float = 1.0 if absf(x - room.area_left) < absf(room.area_right - x) else -1.0
	var walk := create_tween()
	walk.tween_property(sister, "global_position:x", x + direction * walk_in, 0.6)
	return walk


func _top_of(room: CameraRoom) -> int:
	return room.camera_top if room.stacked else _own_top


func _bottom_of(room: CameraRoom) -> int:
	return room.camera_bottom if room.stacked else _own_bottom
