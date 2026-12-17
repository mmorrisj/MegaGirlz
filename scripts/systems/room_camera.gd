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
var _last_x: float = 0.0

@onready var _pan: CameraLimitsPan = $CameraPan


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pan.process_mode = Node.PROCESS_MODE_ALWAYS
	_pan.camera = camera
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	# After the party has picked who is on stage.
	_start.call_deferred()


func is_transitioning() -> bool:
	return _transitioning


func _start() -> void:
	_last_x = party.get_active().global_position.x
	var room: CameraRoom = _room_at(_last_x)
	if room:
		_cut_to(room)


func _physics_process(_delta: float) -> void:
	if _transitioning or get_tree().paused:
		return
	var sister: Sister = party.get_active()
	var x: float = sister.global_position.x
	var moved: float = absf(x - _last_x)
	_last_x = x
	if current_room and current_room.contains_x(x):
		return
	var room: CameraRoom = _room_at(x)
	if room == null or room == current_room:
		return
	if moved > teleport_distance or current_room == null:
		_cut_to(room)
	else:
		_transition_to(room, sister)


func _room_at(x: float) -> CameraRoom:
	for child in get_children():
		var room := child as CameraRoom
		if room and room.contains_x(x):
			return room
	return null


func _cut_to(room: CameraRoom) -> void:
	current_room = room
	camera.limit_left = room.camera_left
	camera.limit_right = room.camera_right
	room_entered.emit(room)


func _transition_to(room: CameraRoom, sister: Sister) -> void:
	_transitioning = true
	current_room = room
	get_tree().paused = true
	# In through whichever edge of the new room she is nearer.
	var x: float = sister.global_position.x
	var direction: float = 1.0 if absf(x - room.area_left) < absf(room.area_right - x) else -1.0
	_pan.pan_to(room.camera_left, room.camera_right)
	var walk := create_tween()
	walk.tween_property(sister, "global_position:x", sister.global_position.x + direction * walk_in, 0.6)
	if _pan.is_panning():
		await _pan.finished
	if walk.is_running():
		await walk.finished
	_last_x = sister.global_position.x
	get_tree().paused = false
	_transitioning = false
	room_entered.emit(room)
