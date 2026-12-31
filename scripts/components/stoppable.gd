class_name Stoppable
extends Node
## Lets Hush's silence stop its parent for a moment: a small robot, a shot or
## a moving ledge. Add it as a direct child of whatever should stop; bosses
## don't have one, so nothing stops them.
##
## While stopped, the parent doesn't move, act or animate. Its touch is
## harmless, but it can still be hit, and a sister can stand on a robot (from
## above; it never pins her). It flickers just before it starts again.

signal stopped
signal resumed

const GROUP: StringName = &"stoppable"
## Only the sisters collide with this layer, so shots and other robots
## ignore the step on top of a stopped robot.
const STEP_LAYER: int = 32  # stopped_robots
const STEP_HEIGHT: float = 4.0

## For a robot: the top of its head as drawn, from its center. She stands
## there; its hit area often reaches higher than its picture.
@export var head_y: float = -14.0
## Tint while stopped.
@export var tint: Color = Color(0.62, 0.55, 1.0)
## Seconds of flickering before it starts again: the warning to get clear.
@export var warn_time: float = 0.5
@export var flicker_rate: float = 10.0

var _time_left: float = 0.0
## What stop() changed, to put back.
var _process_mode: Node.ProcessMode
var _modulate: Color
var _hurtbox: Hurtbox = null
var _step: StaticBody2D = null

@onready var _target: Node2D = get_parent()


func _ready() -> void:
	add_to_group(GROUP)
	# Keeps counting while the parent is stopped.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for sibling in _target.get_children():
		if sibling is Hurtbox:
			_hurtbox = sibling


func is_stopped() -> bool:
	return _time_left > 0.0


func stop(seconds: float) -> void:
	if not is_stopped():
		_halt()
	_time_left = maxf(_time_left, seconds)


## The box around its collision shapes, in the level.
func get_bounds() -> Rect2:
	var bounds := Rect2(_target.global_position, Vector2.ZERO)
	var owners: Array[Node] = [_target]
	if _hurtbox:
		owners.append(_hurtbox)
	for parent in owners:
		for child in parent.get_children():
			var collision := child as CollisionShape2D
			if collision and collision.shape:
				bounds = bounds.merge(collision.global_transform * collision.shape.get_rect())
	return bounds


## True if any of it is within `radius` of `center`.
func is_within(center: Vector2, radius: float) -> bool:
	var bounds: Rect2 = get_bounds()
	return center.distance_to(center.clamp(bounds.position, bounds.end)) <= radius


func _physics_process(delta: float) -> void:
	if not is_stopped():
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_resume()
	elif _time_left < warn_time:
		_target.modulate = tint if int(_time_left * flicker_rate * 2.0) % 2 == 0 else _modulate


func _halt() -> void:
	_process_mode = _target.process_mode
	_modulate = _target.modulate
	var object := _target as PhysicsBody2D
	if object:
		# A disabled body normally leaves the physics world: a stopped ledge
		# would drop whoever is on it.
		object.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	if _hurtbox:
		# Still counts down after a hit, so more than one hit can land.
		_hurtbox.process_mode = Node.PROCESS_MODE_PAUSABLE
		_add_step()
	_target.process_mode = Node.PROCESS_MODE_DISABLED
	_target.modulate = tint
	stopped.emit()


func _resume() -> void:
	_time_left = 0.0
	_target.process_mode = _process_mode
	_target.modulate = _modulate
	var object := _target as PhysicsBody2D
	if object:
		object.disable_mode = CollisionObject2D.DISABLE_MODE_REMOVE
	if _hurtbox:
		_hurtbox.process_mode = Node.PROCESS_MODE_INHERIT
	if _step:
		_step.queue_free()
		_step = null
	resumed.emit()


## Something to stand on along the top of the robot.
func _add_step() -> void:
	var bounds: Rect2 = get_bounds()
	var box := RectangleShape2D.new()
	box.size = Vector2(bounds.size.x, STEP_HEIGHT)
	var collision := CollisionShape2D.new()
	collision.shape = box
	collision.one_way_collision = true
	_step = StaticBody2D.new()
	_step.collision_layer = STEP_LAYER
	_step.collision_mask = 0
	_step.add_child(collision)
	# This node has no place in the level, so the step's position is global.
	_step.position = Vector2(bounds.get_center().x, _target.global_position.y + head_y + STEP_HEIGHT / 2.0)
	add_child(_step)
