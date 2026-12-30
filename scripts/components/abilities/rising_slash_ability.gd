class_name RisingSlashAbility
extends SisterAbility
## Gigi: holding up while attacking on the ground launches her into a rising
## slash, the counterpart to Lucy's smash. She can steer a little on the way
## up and is safe until the top. If she hit something she stays safe a moment
## longer; if she missed, the fall leaves her open. Ground only: in the air an
## attack is always the overhead slash.

## Emitted when she takes off.
signal rose

@export var sound: SfxRecipe = preload("res://assets/audio/sfx/rising_slash.tres")
## Peak height relative to a full jump.
@export_range(0.1, 1.5) var height_scale: float = 1.0
## Sideways speed she can steer with on the way up.
@export var steer_speed: float = 60.0
## Hits as hard as Lucy's smash.
@export var damage: int = 2
## After a hit she stays safe this long, so she doesn't end the rise inside an
## enemy that survived it.
@export var hit_invulnerable_time: float = 0.6
## She pushes on this long against a ceiling, so one that breaks (a hatch)
## has time to give way without costing her any height.
@export var ceiling_push_time: float = 0.07

var _rising: bool = false
## Upward speed, kept apart from the body's, which a ceiling sets to zero.
var _speed: float = 0.0
var _push_left: float = 0.0
var _hitbox: Hitbox
var _arc: SlashArc


func _ready() -> void:
	super()
	add_sound(rose, sound)
	_hitbox = Hitbox.new()
	_hitbox.name = "RisingSlashHitbox"
	_hitbox.attack = &"rising_slash"
	_hitbox.damage = damage
	_hitbox.collision_layer = 8  # player_attacks
	_hitbox.collision_mask = 4  # enemies
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	# From her feet to the tip of the raised blade, mostly in front of her.
	rect.size = Vector2(38, 80)
	shape.shape = rect
	shape.position = Vector2(9, -22)
	_hitbox.add_child(shape)
	_hitbox.hit_landed.connect(_on_hit_landed)
	# The air slash's trail, swept the other way: from low in front to
	# overhead. Its circle passes through the tip of the blade in both
	# rising_slash frames.
	_arc = SlashArc.new()
	_arc.name = "RisingSlashArc"
	_arc.position = Vector2(1, -30)
	_arc.radius = 33.0
	_arc.thickness = 11.0
	_arc.start_angle = 65.0
	_arc.end_angle = -70.0
	_arc.delay = 0.0
	_arc.sweep_time = 0.09
	_arc.fade_time = 0.18
	_arc.set_color(body.signature_color)
	# The sister sets up her own node references after her children are
	# ready, so attach once she is.
	_attach.call_deferred()


func _attach() -> void:
	# Under Visual so they flip with her facing.
	var visual: Node = body.get_sprite().get_parent()
	visual.add_child(_hitbox)
	visual.add_child(_arc)


func _on_hit_landed(_hurtbox: Hurtbox) -> void:
	body.get_hurtbox().make_invulnerable(hit_invulnerable_time)


func is_rising() -> bool:
	return _rising


func get_rising_hitbox() -> Hitbox:
	return _hitbox


func try_attack() -> bool:
	if _rising:
		return true  # Already swinging; no overhead slash on top.
	if not body.is_on_floor() or not body.input.is_up_held():
		return false
	body.cancel_other_abilities(self)
	_rising = true
	_speed = -sqrt(2.0 * body.get_gravity_strength() * body.jump_height * height_scale)
	_push_left = ceiling_push_time
	body.velocity.y = _speed
	_hitbox.set_deferred(&"monitoring", true)
	_arc.play()
	rose.emit()
	return true


func process_movement(delta: float) -> bool:
	if not _rising:
		return false
	if body.is_on_ceiling():
		_push_left -= delta
	else:
		_speed += body.get_gravity_strength() * delta
	# At the top, or stopped by a ceiling.
	if _speed >= 0.0 or _push_left <= 0.0:
		body.velocity.y = maxf(_speed, 0.0)
		cancel()
		return false
	body.velocity.y = _speed
	# Only drifts: turning mid-slash would flip the blade.
	body.velocity.x = signf(body.input.get_move_axis()) * steer_speed if body.input else 0.0
	return true


## The blade clears her way up; a fall after a miss doesn't protect her.
func is_invulnerable() -> bool:
	return _rising


func get_animation_override() -> StringName:
	return &"rising_slash" if _rising else &""


func cancel() -> void:
	_rising = false
	_hitbox.set_deferred(&"monitoring", false)
	_arc.stop()
