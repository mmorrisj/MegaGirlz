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

## Frames of the swing animation, by where the rope pulls her.
enum SwingPose {
	TRAILING,  ## The point is ahead: arms forward, legs trailing.
	OVERHEAD,  ## Passing under it: knees come forward.
	BEHIND,  ## Past it: arms reach back, legs lead.
}

## Emitted when the rope catches a point.
signal attached

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")
## Emitted when she lets go (or the rope drops for any other reason).
signal released
## Emitted when the point she could catch right now changes (null: none).
## It is the point that glows, so a hint built on it never lies.
signal target_changed(point: GrapplePoint)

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
@export_group("Release")
## Upward kick when she lets go, so a release at the bottom of the swing
## still carries her up and onto ledges.
@export var release_lift: float = 80.0
## Her horizontal speed is multiplied by this when she lets go.
@export var release_speed_scale: float = 1.15

@export_group("Effects")
## Above this speed the swing leaves afterimages.
@export var afterimage_speed: float = 120.0
@export var afterimage_interval: float = 0.05
## Above 1.0 so afterimages glow with HDR glow.
@export var afterimage_brightness: float = 1.9

@export_group("Pose")
## How long the rope-throw pose shows after the rope catches.
@export var throw_time: float = 0.12
## Where the rope leaves her in each frame of the swing pose (see SwingPose),
## relative to her center when facing right: her raised front hand.
@export var hand_offsets: PackedVector2Array = [Vector2(11, -31), Vector2(11, -31), Vector2(-12, -31)]
## The rope counts as overhead within this angle of straight up.
@export_range(0.0, 45.0, 1.0, "radians_as_degrees") var overhead_angle: float = deg_to_rad(15.0)
## The hand flung back in the rope-throw pose.
@export var throw_hand_offset: Vector2 = Vector2(-22, -17)

@export_group("Sounds")
@export var attach_sound: SfxRecipe = preload("res://assets/audio/sfx/grapple_attach.tres")
@export var release_sound: SfxRecipe = preload("res://assets/audio/sfx/grapple_release.tres")

var _attached: bool = false
## The point she hangs from, or the last one.
var _point: GrapplePoint = null
var _anchor: Vector2 = Vector2.ZERO
var _length: float = 0.0
## Seconds left in the rope-throw pose.
var _throw_left: float = 0.0
var _afterimage_timer: float = 0.0
## The point glowing because she could catch it right now, or null.
var _highlighted: GrapplePoint = null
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
	add_sound(attached, attach_sound)
	add_sound(released, release_sound)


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
		# The glow and the grab use the same target, so the hint never lies.
		var target: GrapplePoint = null
		if input and not body.is_on_floor():
			target = _find_target()
		_set_highlight(target)
		if target and input.is_ability_just_pressed():
			_attach(target)
		if not _attached:
			return false
	if body.is_on_floor():
		_detach()
		return false
	if input == null or not input.is_ability_held():
		_detach()
		_launch()
		return false
	_throw_left -= delta
	_swing(delta, input.get_move_axis())
	_update_rope()
	_update_afterimages(delta)
	return true


## Attacks are swallowed while swinging.
func try_attack() -> bool:
	return _attached


func get_animation_override() -> StringName:
	if not _attached:
		return &""
	return &"rope_throw" if _throw_left > 0.0 else &"swing"


func get_animation_frame() -> int:
	return -1 if _throw_left > 0.0 else _get_swing_pose()


func cancel() -> void:
	_set_highlight(null)
	_detach()


## The point the rope would catch now: the nearest one in reach, above her,
## not too far behind her, with a clear line. Null if there is none.
func _find_target() -> GrapplePoint:
	var best: GrapplePoint = null
	var best_distance: float = max_range
	for node in get_tree().get_nodes_in_group(GrapplePoint.GROUP):
		var point := node as GrapplePoint
		if not point.catchable:
			continue
		var offset: Vector2 = point.global_position - body.global_position
		if offset.y > -min_height or offset.x * body.facing < -reach_behind:
			continue
		var distance: float = offset.length()
		if distance > best_distance or not _has_line_of_sight(point.global_position):
			continue
		best = point
		best_distance = distance
	return best


func _attach(point: GrapplePoint) -> void:
	_set_highlight(null)
	_attached = true
	_point = point
	_point.set_held(true)
	_anchor = point.global_position
	_length = maxf(body.global_position.distance_to(_anchor), min_length)
	_throw_left = throw_time
	body.cancel_other_abilities(self)
	body.leave_belt()
	_rope.visible = true
	_update_rope()
	_spawn_spark(_anchor)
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


func _get_swing_pose() -> SwingPose:
	var to_anchor: Vector2 = _anchor - body.global_position
	# From straight up, positive toward the way she faces.
	var angle: float = Vector2.UP.angle_to(Vector2(to_anchor.x * body.facing, to_anchor.y))
	if angle > overhead_angle:
		return SwingPose.TRAILING
	return SwingPose.OVERHEAD if angle > -overhead_angle else SwingPose.BEHIND


func _update_rope() -> void:
	var offset: Vector2 = throw_hand_offset if _throw_left > 0.0 else hand_offsets[_get_swing_pose()]
	var hand: Vector2 = body.global_position + Vector2(offset.x * body.facing, offset.y)
	_rope.points = PackedVector2Array([hand, _anchor])


func _set_highlight(point: GrapplePoint) -> void:
	if point == _highlighted:
		return
	if is_instance_valid(_highlighted):
		_highlighted.set_highlighted(false)
	_highlighted = point
	if point:
		point.set_highlighted(true)
	target_changed.emit(point)


## Letting go: keep the swing's speed, a little faster, with a kick upward.
func _launch() -> void:
	body.velocity.x *= release_speed_scale
	body.velocity.y -= release_lift
	body.carry_momentum(body.velocity.x)


func _update_afterimages(delta: float) -> void:
	_afterimage_timer -= delta
	if body.velocity.length() < afterimage_speed or _afterimage_timer > 0.0:
		return
	_afterimage_timer = afterimage_interval
	Afterimage.spawn(body, afterimage_brightness, 0.15)


func _spawn_spark(at: Vector2) -> void:
	var spark: CPUParticles2D = SPARK_SCENE.instantiate()
	var color: Color = body.signature_color
	spark.color = Color(color.r * 1.4, color.g * 1.4, color.b * 1.4)
	spark.amount = 8
	spark.gravity = Vector2.ZERO
	body.get_parent().add_child(spark)
	spark.global_position = at


func _detach() -> void:
	if not _attached:
		return
	_attached = false
	if is_instance_valid(_point):
		_point.set_held(false)
	_rope.visible = false
	released.emit()
