class_name Sister
extends CharacterBody2D
## A playable sister: run, jump, and fight with her weapon (sword or shuriken).
##
## Shared by Gigi, Evie, Lucy, and Hush. Each sister's abilities are SisterAbility
## child components (e.g. Gigi's dash), not subclasses; she can have several.
## Game-feel effects listen to this node's signals instead of living in this
## script.

signal jumped
## fall_speed is the downward speed just before touching the ground.
signal landed(fall_speed: float)
## Emitted when a ground sword slash starts.
signal attacked
## Emitted when an overhead slash starts in the air.
signal air_attacked
## Emitted when a shuriken is thrown.
signal threw
## Emitted when this sister takes over from another during a swap.
signal swapped_in
## Emitted when she takes a hit (before any knock-out).
signal hurt

enum Weapon { SWORD, SHURIKEN }
enum AttackKind { GROUND, AIR, THROW }

## Identifies this sister: her outfit, sword slash, and swap beam use it.
@export var signature_color: Color = Color.CYAN
## Brightness of her robot visor and chest core (above 1.0 glows). They glow
## in her signature color, mixed toward white so they read as lights.
@export var robot_glow_brightness: float = 1.8
## Lightest hair shade; darker shades are derived from it. The boots share
## the hair colors in the base sprite.
@export var hair_color: Color = Color(1.0, 0.663, 0.224)
## Her skin and its shade. The defaults are the base sprite's own.
@export var skin_color: Color = Color(1.0, 0.694, 0.392)
@export var skin_shade_color: Color = Color(0.843, 0.494, 0.294)
## Optional art drawn over the shared sprite to give this sister her own look
## (e.g. Evie's bangs). Must mirror the base sprite's animations and frames.
@export var hairstyle_frames: SpriteFrames
## Optional replacement for the shared sprite, for changes an overlay can't
## make because they remove pixels (e.g. Gigi's braid). Same palette as the
## base, so recoloring still works. Must mirror the base animations and frames.
@export var body_frames: SpriteFrames
## Sword: ground slash and overhead air slash. Shuriken: thrown stars, on the
## ground or in the air, level, straight up, or diagonally up.
@export var weapon: Weapon = Weapon.SWORD

@export_group("Run")
@export var run_speed: float = 140.0
## How fast air speed from a launch (e.g. letting go of Lucy's rope) fades
## toward the run speed the player is holding, in px/s per second.
@export var launch_drag: float = 300.0

@export_group("Jump")
## Peak height of a full (held) jump, in pixels.
@export var jump_height: float = 72.0
## Seconds from takeoff to the peak of a full jump.
@export var time_to_apex: float = 0.35
@export var fall_gravity_multiplier: float = 1.3
@export var max_fall_speed: float = 420.0
## Upward speed is multiplied by this when jump is released early.
@export_range(0.0, 1.0) var jump_cut_multiplier: float = 0.4
## Grace period to still jump after walking off a ledge.
@export var coyote_time: float = 0.08
## A jump pressed this long before landing still fires on landing.
@export var jump_buffer_time: float = 0.1

@export_group("Attack")
## Length of a slash; matches the attack animation, whose wind-up frames are
## short so the blade swings about 0.1 s after the button.
@export var attack_duration: float = 0.42
## Seconds into the slash when the sword starts and stops hitting (the
## frames where the blade sweeps forward).
@export var attack_active_start: float = 0.08
@export var attack_active_end: float = 0.28

@export_group("Air attack")
## Overhead slash used when attacking in the air. Landing cuts it short.
@export var air_attack_duration: float = 0.32
@export var air_attack_active_start: float = 0.08
@export var air_attack_active_end: float = 0.24

@export_group("Hurt")
## Speed she is thrown back (away from the hit) and up when hurt.
@export var hurt_knockback: Vector2 = Vector2(110.0, -150.0)
## Seconds she can't act after a hit.
@export var hurt_stun_time: float = 0.3
@export_range(0.0, 1.0) var hurt_shake: float = 0.35

## How fast a push (e.g. a gadget's kick) fades, in px/s per second.
@export var push_drag: float = 1000.0

@export_group("Throw")
## How long the throwing pose holds before she can throw again.
@export var throw_duration: float = 0.2

## The player controlling this sister. Null means no one (she stands still).
var input: PlayerInput = null
## 1 = facing right, -1 = facing left.
var facing: int = 1

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _is_rising_from_jump: bool = false
## Which slash is playing; only meaningful while is_attacking().
var attack_kind: AttackKind = AttackKind.GROUND
## Which way the latest shuriken was thrown (a unit vector).
var throw_direction: Vector2 = Vector2.RIGHT

## Seconds left before she can act again after a hit.
var _stun_left: float = 0.0
## Horizontal speed carried from a launch, or 0. Ends on landing.
var _launch_speed: float = 0.0
## Extra horizontal speed from a push (see push_back), fading to 0.
var _push_speed: float = 0.0
## Speed of the belt she stands on or jumped off, or 0. See ConveyorBelt.
var _belt_speed: float = 0.0
## Seconds since the current slash started, or -1 when not attacking.
var _attack_time: float = -1.0
## This sister's abilities (SisterAbility children), in child order, and
## then her gadget, if she carries one. Each
## hook asks them in this order; see _ready() for how they share a frame.
var _abilities: Array[SisterAbility] = []

@onready var _visual: Node2D = $SquashPivot/Visual
@onready var _sprite: AnimatedSprite2D = $SquashPivot/Visual/Sprite
@onready var _collision: CollisionShape2D = $CollisionShape2D
@onready var _swap_beam: SwapBeam = $SquashPivot/Visual/SwapBeam
@onready var _sword_hitbox: Area2D = $SquashPivot/Visual/SwordHitbox
@onready var _air_slash_hitbox: Area2D = $SquashPivot/Visual/AirSlashHitbox
@onready var _slash_arc: SlashArc = $SquashPivot/Visual/SlashArc
@onready var _hairstyle: SpriteOverlay = $SquashPivot/Visual/Hairstyle
@onready var _robot_glow: SpriteOverlay = $SquashPivot/Visual/RobotGlow
@onready var _thrower: ShurikenThrower = $SquashPivot/Visual/ShurikenThrower
@onready var _health: HealthComponent = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _gadget_slot: GadgetSlot = $GadgetSlot


func _ready() -> void:
	_apply_palette()
	_swap_beam.set_color(signature_color)
	_slash_arc.set_color(signature_color)
	set_glow_strength(1.0)
	if body_frames:
		_sprite.sprite_frames = body_frames
	_hairstyle.sprite_frames = hairstyle_frames
	_hairstyle.visible = hairstyle_frames != null
	_hairstyle.sync()
	# Movement: the first ability that takes control owns the frame, and the
	# ones after it wait (so a second ability can't fire mid-dash). Air jump
	# and attack: the first that handles it wins. Animation: the first
	# non-empty override wins. Leaving the stage cancels them all.
	for child in get_children():
		if child is SisterAbility:
			_abilities.append(child)
	_hurtbox.hit.connect(_on_hurt)
	_hurtbox.guard = _is_protected_by_ability


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_stun_left -= delta
	if is_stunned():
		# Knocked back: no control until the stun ends; the push slides out.
		_apply_gravity(delta)
		velocity.x = move_toward(velocity.x, 0.0, hurt_knockback.x * 2.0 * delta)
		_move_and_report_landing()
		return
	var ability_moving: bool = _process_ability_movement(delta)
	if ability_moving:
		# E.g. a dash: she'd glide along in the slash pose.
		_cancel_ground_slash()
	else:
		_apply_gravity(delta)
	_update_attack(delta)
	if input:
		if not ability_moving:
			_handle_run(delta)
			_apply_push(delta)
			_handle_jump()
		_handle_attack(ability_moving)
	elif not ability_moving:
		velocity.x = 0.0
	_move_and_report_landing()


func _move_and_report_landing() -> void:
	var was_on_floor: bool = is_on_floor()
	var fall_speed: float = velocity.y
	# On the ground Godot carries her along. In the air she keeps the belt's
	# speed until she lands, so hopping doesn't beat it.
	var pull: float = 0.0 if was_on_floor else _belt_speed
	velocity.x += pull
	move_and_slide()
	if pull != 0.0:
		velocity.x = 0.0 if is_on_wall() else velocity.x - pull
	if is_on_floor():
		_belt_speed = ConveyorBelt.speed_under(self)
	if is_on_floor() and not was_on_floor:
		landed.emit(fall_speed)


func get_health() -> HealthComponent:
	return _health


func get_hurtbox() -> Hurtbox:
	return _hurtbox


func get_gadget_slot() -> GadgetSlot:
	return _gadget_slot


## Gives her another ability while playing. It is asked after the others.
func add_ability(ability: SisterAbility) -> void:
	add_child(ability)
	_abilities.append(ability)


func remove_ability(ability: SisterAbility) -> void:
	_abilities.erase(ability)
	ability.queue_free()


## Puts her at `at`, standing still, safe for `invulnerable_time`, with the
## arrival beam (a respawn or a hand-over after a knock-out).
func arrive_at(at: Vector2, invulnerable_time: float) -> void:
	global_position = at
	_jump_there.call_deferred()
	velocity = Vector2.ZERO
	_stun_left = 0.0
	_launch_speed = 0.0
	_push_speed = 0.0
	_belt_speed = 0.0
	_end_attack()
	for ability in _abilities:
		ability.cancel()
	_hurtbox.make_invulnerable(invulnerable_time)
	swapped_in.emit()


## Tells the physics server she is here now. Left alone it moves a character
## only in its next step, and for that step she would still be where she was,
## or where she left the stage: old checkpoints, spikes and boss doors would
## notice her. Making the body static for a moment moves it at once. Deferred,
## since Godot refuses this inside a physics callback.
func _jump_there() -> void:
	var body: RID = get_rid()
	PhysicsServer2D.body_set_mode(body, PhysicsServer2D.BODY_MODE_STATIC)
	PhysicsServer2D.body_set_state(body, PhysicsServer2D.BODY_STATE_TRANSFORM, global_transform)
	PhysicsServer2D.body_set_mode(body, PhysicsServer2D.BODY_MODE_KINEMATIC)


## True for a moment after a hit, while she can't act.
func is_stunned() -> bool:
	return _stun_left > 0.0


func _is_protected_by_ability() -> bool:
	return _abilities.any(func(ability: SisterAbility) -> bool: return ability.is_invulnerable())


func _on_hurt(_damage: int, from: Vector2, _attack: StringName) -> void:
	_end_attack()
	for ability in _abilities:
		ability.cancel()
	_launch_speed = 0.0
	_push_speed = 0.0
	var away: float = signf(global_position.x - from.x)
	if away == 0.0:
		away = float(-facing)
	velocity = Vector2(away * hurt_knockback.x, hurt_knockback.y)
	_stun_left = hurt_stun_time
	ShakeCamera.shake(get_tree(), hurt_shake)
	hurt.emit()


## Puts this sister on stage (visible, colliding, processing) or takes her off.
func set_active(active: bool) -> void:
	visible = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	# Deferred: a knock-out swaps sisters inside a physics callback, where
	# Godot refuses to switch shapes. The next one would have no collision
	# and fall through every floor.
	_collision.set_deferred(&"disabled", not active)
	# Off stage she can't be hit.
	_hurtbox.set_deferred(&"monitorable", active)
	if not active:
		_stun_left = 0.0
		_push_speed = 0.0
		input = null
		_end_attack()
		for ability in _abilities:
			ability.cancel()


func is_attacking() -> bool:
	return _attack_time >= 0.0


## True during a ground slash: she stands her ground and keeps her facing.
## Jumping or an ability such as the dash cancels the slash.
func is_planted() -> bool:
	return is_attacking() and attack_kind == AttackKind.GROUND and is_on_floor()


func get_sprite() -> AnimatedSprite2D:
	return _sprite


func get_collision_shape() -> CollisionShape2D:
	return _collision


## False only while she is crouched (sliding) under something too low to
## stand up in.
func has_headroom() -> bool:
	var height: float = (_collision.shape as RectangleShape2D).size.y
	var rise: float = height * (1.0 - _collision.scale.y)
	return is_zero_approx(rise) or not test_move(global_transform, Vector2(0, -rise))


## Animation the ability wants shown instead of movement (e.g. the dash pose),
## or empty.
func get_ability_animation() -> StringName:
	for ability in _abilities:
		var animation: StringName = ability.get_animation_override()
		if not animation.is_empty():
			return animation
	return &""


## Frame of the ability's animation to hold, or -1 to play it normally.
func get_ability_animation_frame() -> int:
	for ability in _abilities:
		if not ability.get_animation_override().is_empty():
			return ability.get_animation_frame()
	return -1


## Cancels every ability except keep. Called by an ability that takes over
## mid-move (e.g. Lucy's rope ends a smash).
func cancel_other_abilities(keep: SisterAbility) -> void:
	for ability in _abilities:
		if ability != keep:
			ability.cancel()


## Keeps horizontal speed_x in the air until she lands or the player steers
## it away (see launch_drag), instead of the usual instant air control.
func carry_momentum(speed_x: float) -> void:
	_launch_speed = speed_x


## Lets go of the pull of a belt she jumped off, e.g. as her rope catches.
func leave_belt() -> void:
	_belt_speed = 0.0


## Pushes her back from where she faces, on top of her own movement.
func push_back(speed: float) -> void:
	_push_speed = -facing * speed


## Downward pull for abilities that move her themselves (e.g. the rope swing).
func get_gravity_strength() -> float:
	return _get_rise_gravity()


func _process_ability_movement(delta: float) -> bool:
	for ability in _abilities:
		if ability.process_movement(delta):
			return true
	return false


# any() stops at the first true, so later abilities are not asked.
func _try_air_jump(ability: SisterAbility) -> bool:
	return ability.try_air_jump()


func _try_attack(ability: SisterAbility) -> bool:
	return ability.try_attack()


## Jumps straight up. height_scale 1.0 is a full jump; holding jump still
## controls the height.
func perform_jump(height_scale: float) -> void:
	_cancel_ground_slash()
	velocity.y = -_get_jump_velocity() * sqrt(height_scale)
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	_is_rising_from_jump = true
	jumped.emit()


## Steps in where `other` stands, keeping her motion so swaps work mid-jump.
func take_over_from(other: Sister) -> void:
	global_position = other.global_position
	_jump_there.call_deferred()
	velocity = other.velocity
	_belt_speed = other._belt_speed
	_set_facing(other.facing)
	_is_rising_from_jump = other._is_rising_from_jump
	_coyote_timer = other._coyote_timer
	swapped_in.emit()


## Freezes her on the first frame of whatever she is doing, e.g. to stand
## firm in a scene instead of bobbing as she breathes.
func hold_still() -> void:
	_sprite.speed_scale = 0.0


## Dims her visor and chest core, e.g. while an ability recharges. 1.0 is
## their full brightness.
func set_glow_strength(strength: float) -> void:
	var glow: Color = signature_color.lerp(Color.WHITE, 0.4) * robot_glow_brightness * strength
	glow.a = 1.0
	_robot_glow.self_modulate = glow


func _apply_palette() -> void:
	var palette := _sprite.material as ShaderMaterial
	if palette == null:
		return
	palette.set_shader_parameter(&"target_outfit", signature_color)
	palette.set_shader_parameter(&"target_outfit_shade", signature_color.darkened(0.5))
	palette.set_shader_parameter(&"target_hair", hair_color)
	palette.set_shader_parameter(&"target_hair_mid", hair_color.darkened(0.3))
	palette.set_shader_parameter(&"target_hair_dark", hair_color.darkened(0.55))
	palette.set_shader_parameter(&"target_skin", skin_color)
	palette.set_shader_parameter(&"target_skin_shade", skin_shade_color)
	palette.set_shader_parameter(&"target_slash", signature_color.lightened(0.45))


func _set_facing(direction: int) -> void:
	facing = direction
	_visual.scale.x = direction


func _get_rise_gravity() -> float:
	return 2.0 * jump_height / (time_to_apex * time_to_apex)


func _get_jump_velocity() -> float:
	return 2.0 * jump_height / time_to_apex


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer -= delta
	_jump_buffer_timer -= delta


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		_is_rising_from_jump = false
		return
	var gravity: float = _get_rise_gravity()
	if velocity.y > 0.0:
		gravity *= fall_gravity_multiplier
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	if velocity.y >= 0.0:
		_is_rising_from_jump = false


func _handle_run(delta: float) -> void:
	if is_planted():
		velocity.x = 0.0
		return
	var axis: float = input.get_move_axis()
	# Digital, Mega Man style: full speed or none, even on an analog stick.
	var target: float = signf(axis) * run_speed
	if not is_zero_approx(_launch_speed) and not is_on_floor():
		# Launched (e.g. off the rope): keep the speed, fading toward the input.
		_launch_speed = move_toward(_launch_speed, target, launch_drag * delta)
		velocity.x = _launch_speed
		if is_equal_approx(_launch_speed, target):
			_launch_speed = 0.0
	else:
		_launch_speed = 0.0
		velocity.x = target
	if axis != 0.0:
		_set_facing(int(signf(axis)))


func _apply_push(delta: float) -> void:
	velocity.x += _push_speed
	_push_speed = move_toward(_push_speed, 0.0, push_drag * delta)


func _handle_jump() -> void:
	if input.is_jump_just_pressed():
		_jump_buffer_timer = jump_buffer_time
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		perform_jump(1.0)
	elif input.is_jump_just_pressed() and _abilities.any(_try_air_jump):
		pass
	elif _is_rising_from_jump and not input.is_jump_held():
		velocity.y *= jump_cut_multiplier
		_is_rising_from_jump = false


func _handle_attack(ability_moving: bool) -> void:
	if not input.is_attack_just_pressed() or is_attacking():
		return
	if _abilities.any(_try_attack):
		return
	if weapon == Weapon.SHURIKEN:
		if not _thrower.can_throw():
			return
		_attack_time = 0.0
		attack_kind = AttackKind.THROW
		throw_direction = _get_throw_direction()
		_thrower.throw(throw_direction)
		threw.emit()
		return
	if ability_moving and is_on_floor():
		return  # A ground slash needs her feet planted.
	_attack_time = 0.0
	if is_on_floor():
		attack_kind = AttackKind.GROUND
		attacked.emit()
	else:
		attack_kind = AttackKind.AIR
		air_attacked.emit()


## Level by default, straight up while holding up, and diagonal while holding
## up and a side.
func _get_throw_direction() -> Vector2:
	if not input.is_up_held():
		return Vector2(facing, 0)
	if is_zero_approx(input.get_move_axis()):
		return Vector2.UP
	return Vector2(facing, -1).normalized()


func _update_attack(delta: float) -> void:
	if not is_attacking():
		return
	if attack_kind == AttackKind.AIR and is_on_floor():
		_end_attack()
		return
	_attack_time += delta
	match attack_kind:
		AttackKind.GROUND:
			_update_slash(attack_duration, attack_active_start, attack_active_end, _sword_hitbox)
		AttackKind.AIR:
			_update_slash(air_attack_duration, air_attack_active_start, air_attack_active_end, _air_slash_hitbox)
		AttackKind.THROW:
			if _attack_time >= throw_duration:
				_end_attack()


## Ends the slash after `duration`; the hitbox is live between the two times.
func _update_slash(duration: float, active_start: float, active_end: float, hitbox: Area2D) -> void:
	if _attack_time >= duration:
		_end_attack()
		return
	hitbox.monitoring = _attack_time >= active_start and _attack_time < active_end


func _cancel_ground_slash() -> void:
	if is_attacking() and attack_kind == AttackKind.GROUND:
		_end_attack()


func _end_attack() -> void:
	if attack_kind == AttackKind.AIR and is_attacking():
		_slash_arc.stop()
	_attack_time = -1.0
	_sword_hitbox.monitoring = false
	_air_slash_hitbox.monitoring = false
