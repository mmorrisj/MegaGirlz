class_name DashAbility
extends SisterAbility
## Gigi: a fast horizontal dash on the ability button, leaving afterimages in
## her color. Gravity pauses while dashing; it works once per jump in the air,
## and jumping cancels it. The dash is an attack, like Evie's slide: it hits
## what she passes through instead of her being hurt by it.

## Emitted when a dash starts.
signal dashed

@export var sound: SfxRecipe = preload("res://assets/audio/sfx/dash.tres")
@export var dash_speed: float = 330.0
@export var dash_time: float = 0.18
## Wait after a dash ends before the next one.
@export var cooldown: float = 0.25
@export var afterimage_interval: float = 0.03
@export var afterimage_fade: float = 0.2
## Above 1.0 so afterimages glow with HDR glow.
@export var afterimage_brightness: float = 1.9
## How much brighter she is while dashing (1.0 = unchanged). Kept neutral:
## tinting her in her color shifts her hair and skin to odd hues.
@export var dash_glow: float = 1.1
@export var dash_damage: int = 1
## After the dash hits something she stays safe this long, so she comes out
## the far side of what she dashed through instead of ending inside it.
@export var hit_invulnerable_time: float = 0.5

var _dash_left: float = 0.0
var _cooldown_left: float = 0.0
var _air_dash_used: bool = false
var _afterimage_timer: float = 0.0
var _hitbox: Hitbox


func _ready() -> void:
	super()
	add_sound(dashed, sound)
	_hitbox = Hitbox.new()
	_hitbox.name = "DashHitbox"
	_hitbox.attack = &"dash"
	_hitbox.damage = dash_damage
	_hitbox.collision_layer = 8  # player_attacks
	_hitbox.collision_mask = 4  # enemies
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	# Her whole body, a little ahead of her.
	rect.size = Vector2(24, 36)
	shape.shape = rect
	shape.position = Vector2(6, 0)
	_hitbox.add_child(shape)
	_hitbox.hit_landed.connect(_on_hit_landed)
	# Bounced off a shield: she still dashes past, and must come out safe.
	_hitbox.hit_blocked.connect(_on_hit_landed)
	# The sister sets up her own node references after her children are
	# ready, so attach once she is.
	_attach_hitbox.call_deferred()


func _attach_hitbox() -> void:
	# Under Visual so it flips with her facing.
	body.get_sprite().get_parent().add_child(_hitbox)


func _on_hit_landed(_hurtbox: Hurtbox) -> void:
	body.get_hurtbox().make_invulnerable(hit_invulnerable_time)


func get_dash_hitbox() -> Area2D:
	return _hitbox


## The dash is her attack: it hits enemies instead of being hurt by them.
func is_invulnerable() -> bool:
	return is_dashing()


func is_dashing() -> bool:
	return _dash_left > 0.0


func process_movement(delta: float) -> bool:
	_cooldown_left -= delta
	if body.is_on_floor():
		_air_dash_used = false
	var input: PlayerInput = body.input
	if is_dashing():
		if input and input.is_jump_just_pressed():
			cancel()
			return false
		_dash_left -= delta
		if _dash_left <= 0.0:
			cancel()
			return false
		body.velocity = Vector2(body.facing * dash_speed, 0.0)
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_spawn_afterimage()
		return true
	if input == null or not input.is_ability_just_pressed() or _cooldown_left > 0.0:
		return false
	if not body.is_on_floor():
		if _air_dash_used:
			return false
		_air_dash_used = true
	body.cancel_other_abilities(self)
	_dash_left = dash_time
	_cooldown_left = dash_time + cooldown
	body.velocity = Vector2(body.facing * dash_speed, 0.0)
	_set_glowing(true)
	_spawn_afterimage()
	_hitbox.monitoring = true
	dashed.emit()
	return true


func get_animation_override() -> StringName:
	return &"dash" if is_dashing() else &""


func cancel() -> void:
	_dash_left = 0.0
	_set_glowing(false)
	if _hitbox:
		_hitbox.set_deferred(&"monitoring", false)


func _set_glowing(glowing: bool) -> void:
	var glow := Color(dash_glow, dash_glow, dash_glow)
	body.get_sprite().self_modulate = glow if glowing else Color.WHITE


func _spawn_afterimage() -> void:
	_afterimage_timer = afterimage_interval
	Afterimage.spawn(body, afterimage_brightness, afterimage_fade)
