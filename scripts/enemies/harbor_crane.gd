class_name HarborCrane
extends Boss
## Boss of Sunset Harbor: a crane on a rail above the deck. It alternates:
## - Slam: it follows the active sister, stops, its light brightens (the
##   warning), and the claw drops where it stands. The claw then sticks in
##   the deck for a moment: the main chance to hit back.
## - Container: it drives off the far side, returns with a container, stops
##   above her and lets go. A beam of light shows where it will land.
## Below half health it gets angry: shorter warnings, and two containers in
## a row.
##
## Each sister has a weakness to exploit:
## - Gigi's rising slash and Lucy's smash do triple damage while the claw is
##   stuck, and shake it loose (so once per slam).
## - Evie's shuriken does double damage while it carries a container, and
##   makes it let go early.
##
## Only the falling claw and falling containers hurt. The cab and the claw
## share one health bar; a swing that touches both counts once.
##
## Its origin is the middle of the cab. It moves along the rail by itself
## and collides with nothing.

## Emitted when a warning starts, before a slam or a drop.
signal warned
## Emitted when the claw hits the deck.
signal slammed
## Emitted when the claw is pulled back up.
signal winched
signal container_dropped(container: CraneContainer)
signal container_landed

enum State { DORMANT, FOLLOW, WARN, SLAM, STUCK, RAISE, FETCH, CARRY, DROP_WARN, PAUSE }

const CONTAINER_SCENE: PackedScene = preload("res://scenes/projectiles/crane_container.tscn")
const SHOCKWAVE_SCENE: PackedScene = preload("res://scenes/vfx/shockwave.tscn")

@export_group("Rail")
## How far from where it was placed it may stop, to each side. Far enough that
## the claw reaches a sister pressed against a gate.
@export var rail_reach: float = 176.0
## How far it drives to be out of sight.
@export var off_screen_reach: float = 300.0
## Distance from the cab down to the deck.
@export var deck_depth: float = 144.0

@export_group("Slam")
@export var follow_speed: float = 120.0
@export var follow_time: float = 1.2
@export var warn_time: float = 0.6
@export var angry_warn_time: float = 0.4
@export var slam_speed: float = 560.0
@export var stuck_time: float = 1.5
@export var raise_speed: float = 130.0
@export_range(0.0, 1.0) var slam_shake: float = 0.5
## Height of the claw below the cab: at rest, and from its middle to its
## tips.
@export var claw_rest: float = 40.0
@export var claw_length: float = 20.0

@export_group("Container")
@export var fetch_speed: float = 280.0
## A little faster than a sister runs, so it catches up.
@export var carry_speed: float = 155.0
## Lets go wherever it is after this long.
@export var max_carry_time: float = 4.0
@export var drop_warn_time: float = 0.5
@export var angry_drop_warn_time: float = 0.35
@export var angry_container_count: int = 2
## The container's middle, below the claw's.
@export var container_offset: float = 18.0
## Pause after a drop.
@export var pause_time: float = 0.7

@export_group("Weaknesses")
@export var stuck_multiplier: int = 3
@export var shuriken_carry_multiplier: int = 2

var state: State = State.DORMANT

var _state_left: float = 0.0
var _home: Vector2
var _target_x: float = 0.0
var _fetch_side: float = 1.0
var _containers_left: int = 0
var _container: CraneContainer = null

@onready var _claw: Node2D = $Claw
@onready var _claw_hitbox: Hitbox = $Claw/Hitbox
@onready var _hurtboxes: Array[Hurtbox] = [$Hurtbox, $Claw/Hurtbox]
@onready var _sight: Area2D = $Sight
@onready var _visual: HarborCraneVisual = $Visual


func _ready() -> void:
	super()
	_home = global_position
	_target_x = _home.x
	for hurtbox in _hurtboxes:
		watch_hurtbox(hurtbox)
	_set_claw(claw_rest)


func is_dormant() -> bool:
	return state == State.DORMANT


func get_container() -> CraneContainer:
	return _container


func start_fight() -> void:
	if state == State.DORMANT:
		_follow()


func reset_fight() -> void:
	state = State.DORMANT
	global_position = _home
	_target_x = _home.x
	_containers_left = 0
	_claw_hitbox.set_deferred(&"monitoring", false)
	if is_instance_valid(_container):
		_container.queue_free()
	_container = null
	_set_claw(claw_rest)
	_health.restore()
	_visual.warning = 0.0
	_visual.hide_beam()
	_visual.play(&"stuck")


func _physics_process(delta: float) -> void:
	if state == State.DORMANT:
		return
	_state_left -= delta
	var target: Sister = _find_target()
	if target:
		_target_x = clampf(target.global_position.x, _home.x - rail_reach, _home.x + rail_reach)
	match state:
		State.FOLLOW:
			_drive_to(_target_x, follow_speed * delta)
			if _state_left <= 0.0:
				_start_warning(State.WARN, warn_time_now())
		State.WARN:
			_visual.warning = 1.0 - maxf(_state_left, 0.0) / warn_time_now()
			if _state_left <= 0.0:
				_slam()
		State.SLAM:
			_set_claw(minf(_claw.position.y + slam_speed * delta, deck_depth - claw_length))
			if _claw.position.y >= deck_depth - claw_length:
				_stick()
		State.STUCK:
			if _state_left <= 0.0:
				_raise()
		State.RAISE:
			_set_claw(maxf(_claw.position.y - raise_speed * delta, claw_rest))
			if _claw.position.y <= claw_rest:
				_containers_left = angry_container_count if is_angry() else 1
				_fetch()
		State.FETCH:
			var edge: float = _home.x + _fetch_side * off_screen_reach
			_drive_to(edge, fetch_speed * delta)
			if is_equal_approx(global_position.x, edge):
				_pick_up()
		State.CARRY:
			_drive_to(_target_x, carry_speed * delta)
			_hold_container()
			var in_reach: bool = absf(global_position.x - _home.x) <= rail_reach
			if in_reach and (absf(global_position.x - _target_x) < 4.0 or _state_left <= 0.0):
				_start_warning(State.DROP_WARN, drop_warn_time_now())
		State.DROP_WARN:
			_visual.warning = 1.0 - maxf(_state_left, 0.0) / drop_warn_time_now()
			if _state_left <= 0.0:
				_drop()
		State.PAUSE:
			if _state_left <= 0.0:
				if _containers_left > 0:
					_fetch()
				else:
					_follow()


func warn_time_now() -> float:
	return angry_warn_time if is_angry() else warn_time


func drop_warn_time_now() -> float:
	return angry_drop_warn_time if is_angry() else drop_warn_time


func _follow() -> void:
	state = State.FOLLOW
	_state_left = follow_time
	_visual.play(&"idle")


func _start_warning(next: State, seconds: float) -> void:
	state = next
	_state_left = seconds
	if next == State.WARN:
		_visual.play(&"warn")
	_visual.show_beam(deck_depth)
	warned.emit()


func _slam() -> void:
	state = State.SLAM
	_visual.warning = 0.0
	_visual.play(&"slam")
	_claw_hitbox.set_deferred(&"monitoring", true)


func _stick() -> void:
	state = State.STUCK
	_state_left = stuck_time
	_claw_hitbox.set_deferred(&"monitoring", false)
	_visual.hide_beam()
	_visual.play(&"stuck")
	ShakeCamera.shake(get_tree(), slam_shake)
	var wave: Shockwave = SHOCKWAVE_SCENE.instantiate()
	wave.set_color(_visual.light_color)
	get_parent().add_child(wave)
	wave.global_position = global_position + Vector2(0, deck_depth)
	slammed.emit()


func _raise() -> void:
	state = State.RAISE
	_visual.play(&"idle")
	winched.emit()


## Off to the side farther from her, so the container comes in from afar.
func _fetch() -> void:
	state = State.FETCH
	_fetch_side = -1.0 if _target_x > _home.x else 1.0
	_visual.play(&"idle")


func _pick_up() -> void:
	state = State.CARRY
	_state_left = max_carry_time
	_containers_left -= 1
	_container = CONTAINER_SCENE.instantiate()
	_container.floor_y = global_position.y + deck_depth
	_container.landed.connect(func() -> void: container_landed.emit())
	get_parent().add_child(_container)
	_hold_container()
	_visual.play(&"carry")
	_visual.show_beam(deck_depth)


func _hold_container() -> void:
	_container.global_position = _claw.global_position + Vector2(0, container_offset)


func _drop() -> void:
	state = State.PAUSE
	_state_left = pause_time
	_visual.warning = 0.0
	_visual.hide_beam()
	_visual.play(&"idle")
	_container.release()
	container_dropped.emit(_container)


func _is_carrying() -> bool:
	return state == State.CARRY or state == State.DROP_WARN


func _drive_to(x: float, step: float) -> void:
	global_position.x = move_toward(global_position.x, x, step)


func _set_claw(y: float) -> void:
	_claw.position.y = y
	_visual.set_claw_height(y)


## The active sister, if she is in its sight area. Off-stage sisters have
## their collision off, so they are never seen.
func _find_target() -> Sister:
	for body in _sight.get_overlapping_bodies():
		var sister := body as Sister
		if sister:
			return sister
	return null


func _weakness_multiplier(attack: StringName) -> int:
	if state == State.STUCK and (attack == &"rising_slash" or attack == &"smash"):
		return stuck_multiplier
	if _is_carrying() and attack == &"shuriken":
		return shuriken_carry_multiplier
	return 1


func _on_weakness(attack: StringName) -> void:
	if attack == &"shuriken":
		_drop()
	else:
		_raise()


## A swing that reaches both the cab and the claw counts once.
func _on_hit(damage: int, from: Vector2, attack: StringName) -> void:
	for hurtbox in _hurtboxes:
		hurtbox.make_invulnerable(hurtbox.invulnerable_time)
	super(damage, from, attack)


func _spark_point(from: Vector2) -> Vector2:
	var claw_at: Vector2 = _claw.global_position
	return claw_at if from.distance_to(claw_at) < from.distance_to(global_position) else global_position


func _burst_color() -> Color:
	return _visual.light_color


func _on_died() -> void:
	if is_instance_valid(_container):
		_container.queue_free()
	EnemyDefeat.burst(_claw, _visual.light_color, 0.0, 0.0)
	super()
