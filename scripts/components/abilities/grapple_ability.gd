class_name GrappleAbility
extends SisterAbility
## Lucy: in mid-air, hold the ability button to fire a rope at the nearest
## GrapplePoint in reach and swing from it like a pendulum. Left/right pumps
## the swing. Letting go keeps her momentum. Landing or being swapped out
## also drops the rope.
##
## The swing is a hand-written rope constraint, not a physics joint: joints
## need a RigidBody2D, and sisters are CharacterBody2D. Each frame gravity
## pulls her down, and while the rope is taut any velocity stretching it is
## removed, so she moves along the arc.

## Emitted when the rope catches a point.
signal attached
## Emitted when she lets go (or the rope drops for any other reason).
signal released

## Farthest a point can be from her center and still catch.
@export var max_range: float = 150.0
## A point must be at least this far above her center.
@export var min_height: float = 16.0
## How far behind her (against her facing) a point may be and still catch.
@export var reach_behind: float = 24.0
## Shortest rope; closer points latch at this length.
@export var min_length: float = 24.0
## Left/right push along the swing while the rope is taut.
@export var pump_acceleration: float = 240.0
@export var max_swing_speed: float = 380.0
## Above 1.0 so the rope glows with HDR glow.
@export var rope_brightness: float = 1.6
## How long the rope-throw pose shows after the rope catches.
@export var throw_time: float = 0.12
## Where the rope leaves her, relative to her center when facing right: the
## raised front hand of the swing pose.
@export var hand_offset: Vector2 = Vector2(12, -25)
## The hand flung back in the rope-throw pose.
@export var throw_hand_offset: Vector2 = Vector2(-22, -17)

var _attached: bool = false
var _anchor: Vector2 = Vector2.ZERO
var _length: float = 0.0
## Seconds left in the rope-throw pose.
var _throw_left: float = 0.0
var _rope: Line2D


func _ready() -> void:
	super()
	_rope = Line2D.new()
	_rope.name = "Rope"
	_rope.width = 1.0
	var glow: Color = body.signature_color * rope_brightness
	glow.a = 1.0
	_rope.default_color = glow
	_rope.visible = false
	# Under a plain Node the line isn't moved by the sister, so its points are
	# in world coordinates.
	add_child(_rope)


func is_attached() -> bool:
	return _attached


func get_anchor() -> Vector2:
	return _anchor


func get_rope_length() -> float:
	return _length


func get_rope() -> Line2D:
	return _rope


func process_movement(delta: float) -> bool:
	var input: PlayerInput = body.input
	if not _attached:
		if input and input.is_ability_just_pressed() and not body.is_on_floor():
			_try_attach()
		if not _attached:
			return false
	if body.is_on_floor():
		_detach()
		return false
	if input == null or not input.is_ability_held():
		_detach()
		body.carry_momentum(body.velocity.x)
		return false
	_throw_left -= delta
	_swing(delta, input.get_move_axis())
	_update_rope()
	return true


## Attacks are swallowed while swinging.
func try_attack() -> bool:
	return _attached


func get_animation_override() -> StringName:
	if not _attached:
		return &""
	return &"rope_throw" if _throw_left > 0.0 else &"swing"


func cancel() -> void:
	_detach()


func _try_attach() -> void:
	var best: GrapplePoint = null
	var best_distance: float = max_range
	for node in get_tree().get_nodes_in_group(GrapplePoint.GROUP):
		var point := node as GrapplePoint
		var offset: Vector2 = point.global_position - body.global_position
		if offset.y > -min_height or offset.x * body.facing < -reach_behind:
			continue
		var distance: float = offset.length()
		if distance > best_distance or not _has_line_of_sight(point.global_position):
			continue
		best = point
		best_distance = distance
	if best == null:
		return
	_attached = true
	_anchor = best.global_position
	_length = maxf(best_distance, min_length)
	_throw_left = throw_time
	body.cancel_other_abilities(self)
	_rope.visible = true
	_update_rope()
	attached.emit()


func _has_line_of_sight(target: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(body.global_position, target, 1)  # world
	query.exclude = [body.get_rid()]
	return body.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _swing(delta: float, axis: float) -> void:
	body.velocity.y += body.get_gravity_strength() * delta
	var offset: Vector2 = body.global_position - _anchor
	var distance: float = offset.length()
	if distance >= _length - 1.0 and distance > 0.0:
		var radial: Vector2 = offset / distance
		var tangent := Vector2(-radial.y, radial.x)
		if tangent.x < 0.0:
			tangent = -tangent
		body.velocity += tangent * axis * pump_acceleration * delta
		var outward: float = body.velocity.dot(radial)
		if outward > 0.0:
			body.velocity -= radial * outward
		if distance > _length:
			# Undo the small drift moving along the arc adds each frame.
			body.global_position = _anchor + radial * _length
	body.velocity = body.velocity.limit_length(max_swing_speed)


func _update_rope() -> void:
	var offset: Vector2 = throw_hand_offset if _throw_left > 0.0 else hand_offset
	var hand: Vector2 = body.global_position + Vector2(offset.x * body.facing, offset.y)
	_rope.points = PackedVector2Array([hand, _anchor])


func _detach() -> void:
	if not _attached:
		return
	_attached = false
	_rope.visible = false
	released.emit()
