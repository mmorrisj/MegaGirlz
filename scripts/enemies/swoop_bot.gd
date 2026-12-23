class_name SwoopBot
extends CharacterBody2D
## Third enemy: a small flying robot. It hovers out of reach of a ground
## slash, drifting around where it was placed. When the active sister stands
## near it, it stops and its eye brightens (the warning), then it swoops
## through the spot where she was and up the other side, and hovers still for
## a moment: the opening to hit back.
##
## It only goes for a sister standing on the ground, so it never knocks her
## out of a jump or off the rope over a pit. A hit breaks off its dive.

## Emitted when a dive starts.
signal swooped
## Emitted just before it disappears.
signal destroyed

enum State { HOVER, WARN, DIVE, CLIMB, REST }

@export_group("Hover")
## How far it drifts to each side of where it was placed.
@export var drift_range: float = 24.0
@export var drift_speed: float = 25.0
## Speed of returning to its place after a dive.
@export var return_speed: float = 60.0
@export var bob_height: float = 3.0
## Bobs per second.
@export var bob_rate: float = 0.8

@export_group("Dive")
## Seconds of warning before a dive.
@export var warn_time: float = 0.5
## Seconds from the start of a dive to the far end of its curve.
@export var dive_time: float = 1.1
## The narrowest a dive may be (start to lowest point), so it still curves
## when she is right underneath.
@export var min_dive_reach: float = 45.0
## It ignores her when she is farther than this from where it was placed.
@export var guard_range: float = 100.0
## Seconds it hovers still after a dive.
@export var rest_time: float = 1.0
@export var climb_speed: float = 110.0

@export_group("When hit")
@export var knockback_speed: float = 120.0
## How long it is thrown back before it climbs again.
@export var stun_time: float = 0.2
@export var hit_stop_time: float = 0.06
@export_range(0.0, 1.0) var hit_shake: float = 0.25
@export_range(0.0, 1.0) var death_shake: float = 0.4
## Chance it leaves a health pickup when destroyed.
@export_range(0.0, 1.0) var drop_chance: float = 0.3

var state: State = State.HOVER
## 1 = facing right, -1 = left.
var facing: int = -1

## Where it was placed: the middle of its drift, at hover height.
var _home: Vector2
## Seconds left in WARN or REST, or seconds since a DIVE started.
var _timer: float = 0.0
var _bob_time: float = 0.0
var _stun_left: float = 0.0
var _dive_from: Vector2
## The lowest point of the dive: where she stood when the warning began.
var _dive_to: Vector2

@onready var _health: HealthComponent = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _sight: Area2D = $Sight
@onready var _visual: SwoopBotVisual = $Visual


func _ready() -> void:
	_home = global_position
	_hurtbox.hit.connect(_on_hit)
	_health.died.connect(_on_died)
	_set_facing(facing)


func get_health() -> HealthComponent:
	return _health


func _physics_process(delta: float) -> void:
	match state:
		State.HOVER:
			_hover(delta)
		State.WARN:
			_warn(delta)
		State.DIVE:
			_dive(delta)
		State.CLIMB:
			_climb(delta)
		State.REST:
			_rest(delta)


func _hover(delta: float) -> void:
	var offset: float = global_position.x - _home.x
	if absf(offset) > drift_range:
		_set_facing(-1 if offset > 0.0 else 1)
	var speed: float = return_speed if absf(offset) > drift_range + 4.0 else drift_speed
	_float_in_place(delta, facing * speed)
	if is_on_wall():
		_set_facing(-facing)
	var target: Sister = _find_target()
	if target:
		_start_warning(target.global_position)


func _start_warning(target: Vector2) -> void:
	state = State.WARN
	_timer = warn_time
	_dive_to = target
	if not is_equal_approx(target.x, global_position.x):
		_set_facing(1 if target.x > global_position.x else -1)
	_visual.play(&"warn")


func _warn(delta: float) -> void:
	_float_in_place(delta, 0.0)
	_timer -= delta
	_visual.warning = 1.0 - maxf(_timer, 0.0) / warn_time
	if _timer <= 0.0:
		state = State.DIVE
		_timer = 0.0
		_dive_from = global_position
		_visual.warning = 0.0
		_visual.play(&"dive")
		swooped.emit()


## Follows a curve down through _dive_to and up the other side.
func _dive(delta: float) -> void:
	_timer += delta
	var progress: float = minf(_timer / dive_time, 1.0)
	var reach: float = maxf(absf(_dive_to.x - _dive_from.x), min_dive_reach)
	# 0 at both ends, 1 at the lowest point.
	var depth: float = 1.0 - pow(1.0 - 2.0 * progress, 2.0)
	var next := Vector2(
		_dive_from.x + facing * reach * 2.0 * progress,
		lerpf(_dive_from.y, _dive_to.y, depth))
	velocity = (next - global_position) / delta
	move_and_slide()
	if progress > 0.5:
		_visual.play(&"hover")
	# Ground or a wall in the way: pull up instead of scraping along it.
	if progress >= 1.0 or get_slide_collision_count() > 0:
		state = State.CLIMB


## Back up to hover height, after being thrown back if it was hit.
func _climb(delta: float) -> void:
	if _stun_left > 0.0:
		_stun_left -= delta
		velocity = velocity.move_toward(Vector2.ZERO, knockback_speed * 4.0 * delta)
		move_and_slide()
		return
	_visual.play(&"hover")
	var height_left: float = _home.y - global_position.y
	velocity = Vector2(0.0, clampf(height_left / delta, -climb_speed, climb_speed))
	move_and_slide()
	# At hover height, or as high as something overhead lets it.
	if absf(_home.y - global_position.y) < 0.5 or is_on_ceiling():
		state = State.REST
		_timer = rest_time
		_bob_time = 0.0
		_visual.play(&"rest")


func _rest(delta: float) -> void:
	_float_in_place(delta, 0.0)
	_timer -= delta
	if _timer <= 0.0:
		state = State.HOVER
		_visual.play(&"hover")


## Bobs around hover height while moving sideways at speed_x.
func _float_in_place(delta: float, speed_x: float) -> void:
	_bob_time += delta
	var target_y: float = _home.y + sin(_bob_time * TAU * bob_rate) * bob_height
	velocity = Vector2(speed_x, clampf((target_y - global_position.y) / delta, -climb_speed, climb_speed))
	move_and_slide()


## The active sister, if she stands within reach with nothing in between.
## Off-stage sisters have their collision off, so they are never seen.
func _find_target() -> Sister:
	for body in _sight.get_overlapping_bodies():
		var sister := body as Sister
		if sister and sister.is_on_floor() and absf(sister.global_position.x - _home.x) <= guard_range \
				and _can_see(sister.global_position):
			return sister
	return null


func _can_see(target: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, target, 1)  # world
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _set_facing(new_facing: int) -> void:
	facing = new_facing
	_visual.scale.x = facing


func _on_hit(_damage: int, from: Vector2, _attack: StringName) -> void:
	velocity = (global_position - from).normalized() * knockback_speed
	_stun_left = stun_time
	state = State.CLIMB
	_visual.warning = 0.0
	_visual.play(&"rest")
	HitStop.freeze(get_tree(), hit_stop_time)
	ShakeCamera.shake(get_tree(), hit_shake)


func _on_died() -> void:
	EnemyDefeat.burst(self, _visual.eye_color, drop_chance, death_shake)
	destroyed.emit()
	queue_free()
