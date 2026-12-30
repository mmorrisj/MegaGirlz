class_name ShieldBot
extends CharacterBody2D
## Fourth enemy: a robot behind a shield as tall as itself. Attacks from the
## front bounce off; from behind or from above they count.
##
## It walks slowly back and forth. When the active sister is close in front,
## its eye glows (the warning), then it shoves forward, shield first, and for
## a moment stands open with the shield on the floor. It turns to face a
## sister behind it, but slowly. The cannon arm breaks the shield for good,
## and then it only walks.

## Emitted when an attack bounces off the shield.
signal deflected
signal shield_broken
## Emitted when a shove starts.
signal shoved
## Emitted just before it disappears.
signal destroyed

enum State { WALK, TURN, WARN, SHOVE, OPEN }

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")
## The top of the robot, from its center.
const TOP: float = -22.0
## Where the shield is held, in front of its center.
const SHIELD_X: float = 11.0

@export var walk_speed: float = 20.0
@export var gravity: float = 900.0
## 1 = facing right, -1 = left.
@export var direction: int = -1
## Seconds to turn around. Until then its back stays open.
@export var turn_time: float = 0.5

@export_group("Shove")
## It shoves when she is this close in front.
@export var shove_range: float = 50.0
@export var warn_time: float = 0.6
@export var shove_distance: float = 40.0
@export var shove_speed: float = 260.0
## Seconds it stands open after a shove.
@export var open_time: float = 0.8

@export_group("Shield")
## Attacks count from above when she is over it, no farther to a side than this.
@export var over_reach: float = 14.0
## A smash lands beside its mark, so it may be this far off.
@export var smash_reach: float = 24.0
@export_range(0.0, 1.0) var deflect_shake: float = 0.1
@export_range(0.0, 1.0) var break_shake: float = 0.45
@export var break_stop_time: float = 0.1

@export_group("When hit")
@export var knockback_speed: float = 90.0
## How long it skids instead of moving after a hit.
@export var stun_time: float = 0.25
@export var hit_stop_time: float = 0.06
@export_range(0.0, 1.0) var hit_shake: float = 0.25
@export_range(0.0, 1.0) var death_shake: float = 0.4
## Chance it leaves a health pickup when destroyed.
@export_range(0.0, 1.0) var drop_chance: float = 0.3

var state: State = State.WALK

var _has_shield: bool = true
## Seconds left in TURN, WARN, SHOVE or OPEN.
var _timer: float = 0.0
var _stun_left: float = 0.0
## Speed it slides at after a hit, fading.
var _skid: float = 0.0

@onready var _health: HealthComponent = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _contact: Hitbox = $ContactHitbox
@onready var _shield_contact: CollisionShape2D = $ContactHitbox/Shield
@onready var _sight: Area2D = $Sight
@onready var _ledge_check: RayCast2D = $LedgeCheck
@onready var _visual: ShieldBotVisual = $Visual


func _ready() -> void:
	_hurtbox.hit.connect(_on_hit)
	_hurtbox.blocker = _blocks
	_hurtbox.blocked.connect(_on_blocked)
	_health.died.connect(_on_died)
	_face(direction)


func get_health() -> HealthComponent:
	return _health


func has_shield() -> bool:
	return _has_shield


## True while the shield is up in front of it.
func is_guarded() -> bool:
	return _has_shield and state != State.OPEN


func _physics_process(delta: float) -> void:
	velocity.y += gravity * delta
	_timer -= delta
	match state:
		State.WALK:
			_walk()
		State.TURN:
			velocity.x = 0.0
			if _timer <= 0.0:
				_face(-direction)
				_enter(State.WALK)
		State.WARN:
			velocity.x = 0.0
			_visual.warning = 1.0 - maxf(_timer, 0.0) / warn_time
			if _timer <= 0.0:
				_enter(State.SHOVE, shove_distance / shove_speed)
				shoved.emit()
		State.SHOVE:
			velocity.x = direction * shove_speed
			if _timer <= 0.0 or _is_blocked_ahead():
				velocity.x = 0.0
				_enter(State.OPEN, open_time)
		State.OPEN:
			velocity.x = 0.0
			if _timer <= 0.0:
				_enter(State.WALK)
	if _stun_left > 0.0:
		_stun_left -= delta
		velocity.x = _skid
		_skid = move_toward(_skid, 0.0, knockback_speed * 4.0 * delta)
	move_and_slide()


func _walk() -> void:
	velocity.x = direction * walk_speed
	if not is_on_floor() or _stun_left > 0.0:
		return
	var target: Sister = _find_target()
	if target:
		var ahead: float = (target.global_position.x - global_position.x) * direction
		if ahead < 0.0:
			_enter(State.TURN, turn_time)
			return
		if _has_shield and ahead <= shove_range:
			_enter(State.WARN, warn_time)
			return
	if not _is_blocked_ahead():
		_visual.play(&"walk")
	elif target:
		# She's out of reach past a ledge or wall: stand guard.
		velocity.x = 0.0
		_visual.play(&"idle")
	else:
		_enter(State.TURN, turn_time)


func _enter(new_state: State, seconds: float = 0.0) -> void:
	state = new_state
	_timer = seconds
	_visual.warning = 0.0
	_visual.play([&"walk", &"turn", &"warn", &"shove", &"open"][state])
	# Deferred: a hit can bring us here inside a physics callback.
	_shield_contact.set_deferred(&"disabled", not is_guarded())


## The active sister, if she is near and level with it. Off-stage sisters
## have their collision off, so they are never seen.
func _find_target() -> Sister:
	for body in _sight.get_overlapping_bodies():
		if body is Sister:
			return body
	return null


## A wall or the end of the floor.
func _is_blocked_ahead() -> bool:
	var facing_wall: bool = is_on_wall() and get_wall_normal().x * direction < 0.0
	return is_on_floor() and (facing_wall or not _ledge_check.is_colliding())


func _face(new_direction: int) -> void:
	direction = new_direction
	_visual.scale.x = direction
	_contact.scale.x = direction
	_ledge_check.position.x = absf(_ledge_check.position.x) * direction
	_ledge_check.force_raycast_update()


## The Hurtbox's blocker: does the shield stop an attack from there?
func _blocks(from: Vector2, attack: StringName) -> bool:
	if not is_guarded():
		return false
	var aside: float = absf(from.x - global_position.x)
	if attack == &"smash" and aside <= smash_reach:
		return false
	if from.y < global_position.y + TOP and aside <= over_reach:
		return false
	return (from.x - global_position.x) * direction > 0.0


func _on_blocked(from: Vector2, attack: StringName) -> void:
	var at := global_position + Vector2(direction * SHIELD_X, clampf(from.y - global_position.y, TOP, 2.0))
	if attack == CannonArm.ATTACK:
		_break_shield(at)
		return
	_spark(at, 8, Color(2.4, 2.4, 2.6))
	ShakeCamera.shake(get_tree(), deflect_shake)
	deflected.emit()


func _break_shield(at: Vector2) -> void:
	_has_shield = false
	_visual.drop_shield()
	_spark(at, 28, Color(1.5, 1.8, 2.4))
	_stagger(-direction)
	_enter(State.WALK)
	HitStop.freeze(get_tree(), break_stop_time)
	ShakeCamera.shake(get_tree(), break_shake)
	shield_broken.emit()


func _spark(at: Vector2, amount: int, color: Color) -> void:
	var spark: CPUParticles2D = SPARK_SCENE.instantiate()
	spark.amount = amount
	spark.color = color
	spark.direction = Vector2(direction, -0.5)
	get_parent().add_child(spark)
	spark.global_position = at


func _stagger(away: float) -> void:
	_skid = away * knockback_speed
	_stun_left = stun_time


func _on_hit(_damage: int, from: Vector2, _attack: StringName) -> void:
	var away: float = signf(global_position.x - from.x)
	_stagger(away if away != 0.0 else float(-direction))
	if state == State.WARN or state == State.SHOVE:
		_enter(State.WALK)  # A hit from behind breaks off its shove.
	HitStop.freeze(get_tree(), hit_stop_time)
	ShakeCamera.shake(get_tree(), hit_shake)


func _on_died() -> void:
	EnemyDefeat.burst(self, _visual.eye_color, drop_chance, death_shake)
	destroyed.emit()
	queue_free()
