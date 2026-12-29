class_name GuardianBot
extends Boss
## Boss of Magic Cliffs: a hulking robot that alternates two attacks.
## - Volley: turns to face the active sister, charges (its visor brightens:
##   the cue to get ready to jump), then fires a row of pellets along the
##   ground.
## - Leap: jumps to where she is standing and lands with a shockwave.
## Below half health it gets angry: shorter pauses and longer volleys.
##
## Each sister has a weakness to exploit, so the fight rewards swapping:
## - Lucy: her smash always does triple damage (land on its head).
## - Evie: a shuriken into the cannon while it charges does double damage
##   and jams the volley before it fires.
## - Gigi: after a leap it is dazed for a moment (its visor dims); her dash
##   through it then does triple damage.
## A weakness hit freezes the game a little longer and throws white sparks.
##
## It sleeps until start_fight() (a BossArena calls it) and ignores hits
## while asleep. reset_fight() puts it back for another attempt.

signal fired(pellet: Projectile)
signal leapt
signal landed

enum State { DORMANT, IDLE, CHARGE, VOLLEY, LEAP }

const PELLET_SCENE: PackedScene = preload("res://scenes/projectiles/energy_pellet.tscn")
const SHOCKWAVE_SCENE: PackedScene = preload("res://scenes/vfx/shockwave.tscn")

@export var gravity: float = 900.0
## 1 = facing right, -1 = left.
@export var facing: int = -1

@export_group("Pacing")
## Pause after waking before the first attack. Short, because it wakes only
## once its health bar has filled up.
@export var intro_time: float = 0.2
## Pause between attacks; the angry pause is used below half health.
@export var rest_time: float = 1.1
@export var angry_rest_time: float = 0.6

@export_group("Volley")
@export var charge_time: float = 0.6
@export var volley_count: int = 2
@export var angry_volley_count: int = 3
## Seconds between pellets in a volley.
@export var volley_gap: float = 0.35
## Where pellets leave the cannon, relative to its center, facing right.
@export var muzzle_offset: Vector2 = Vector2(20, -5)

@export_group("Leap")
@export var leap_speed: float = 380.0
@export var max_leap_run: float = 220.0
@export_range(0.0, 1.0) var landing_shake: float = 0.5

@export_group("Weaknesses")
## Lucy's smash, any time.
@export var smash_multiplier: int = 3
## Evie's shuriken while it charges a volley (also jams the volley).
@export var shuriken_charge_multiplier: int = 2
## Gigi's dash while it is dazed after landing.
@export var dash_daze_multiplier: int = 3
## How long a landing leaves it dazed (never longer than its rest).
@export var daze_time: float = 0.8

var state: State = State.DORMANT

var _state_left: float = 0.0
var _shots_left: int = 0
var _next_is_leap: bool = false
var _home: Vector2
var _daze_left: float = 0.0

@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _sight: Area2D = $Sight
@onready var _visual: GuardianBotVisual = $Visual


func _ready() -> void:
	super()
	_home = global_position
	watch_hurtbox(_hurtbox)
	_set_facing(facing)


func is_dormant() -> bool:
	return state == State.DORMANT


func start_fight() -> void:
	if state == State.DORMANT:
		_rest(intro_time)


## Back to where it started, asleep and at full health.
func reset_fight() -> void:
	state = State.DORMANT
	global_position = _home
	velocity = Vector2.ZERO
	_next_is_leap = false
	_health.restore()
	_visual.charge = 0.0
	_visual.pose = &"idle"
	_daze_left = 0.0


func is_dazed() -> bool:
	return _daze_left > 0.0


func _physics_process(delta: float) -> void:
	_daze_left = maxf(_daze_left - delta, 0.0)
	velocity.y += gravity * delta
	if state != State.LEAP:
		velocity.x = 0.0
	var was_airborne: bool = not is_on_floor()
	move_and_slide()
	_state_left -= delta
	match state:
		State.IDLE:
			if _state_left <= 0.0:
				_start_next_attack()
		State.CHARGE:
			_visual.charge = 1.0 - maxf(_state_left, 0.0) / charge_time
			if _state_left <= 0.0:
				_visual.charge = 0.0
				state = State.VOLLEY
				_shots_left = angry_volley_count if is_angry() else volley_count
				_state_left = 0.0
		State.VOLLEY:
			if _state_left <= 0.0:
				_fire()
				_shots_left -= 1
				_state_left = volley_gap
				if _shots_left <= 0:
					_rest(rest_time_now())
		State.LEAP:
			if was_airborne and is_on_floor() and velocity.y >= 0.0:
				_land()
	_visual.angry = is_angry()
	_visual.dazed = is_dazed()
	_visual.pose = _pose()


func _pose() -> StringName:
	match state:
		State.CHARGE, State.VOLLEY:
			return &"charge"
		State.LEAP:
			return &"rise" if velocity.y < 0.0 else &"fall"
	return &"idle"


func rest_time_now() -> float:
	return angry_rest_time if is_angry() else rest_time


func _rest(seconds: float) -> void:
	state = State.IDLE
	_state_left = seconds


func _start_next_attack() -> void:
	var target: Sister = _find_target()
	if target:
		_set_facing(1 if target.global_position.x > global_position.x else -1)
	if _next_is_leap:
		_leap(target)
	else:
		state = State.CHARGE
		_state_left = charge_time
	_next_is_leap = not _next_is_leap


func _leap(target: Sister) -> void:
	state = State.LEAP
	# Time in the air for a jump that lands back at the same height.
	var air_time: float = 2.0 * leap_speed / gravity
	var run: float = 0.0
	if target:
		run = clampf(target.global_position.x - global_position.x, -max_leap_run, max_leap_run)
	velocity = Vector2(run / air_time, -leap_speed)
	leapt.emit()


func _land() -> void:
	velocity.x = 0.0
	ShakeCamera.shake(get_tree(), landing_shake)
	var wave: Shockwave = SHOCKWAVE_SCENE.instantiate()
	wave.set_color(_visual.eye_color)
	get_parent().add_child(wave)
	wave.global_position = global_position + Vector2(0, 16)
	landed.emit()
	_rest(rest_time_now())
	_daze_left = minf(daze_time, rest_time_now())


## The active sister, if she is in its sight area. Off-stage sisters have
## their collision off, so they are never seen.
func _find_target() -> Sister:
	for body in _sight.get_overlapping_bodies():
		var sister := body as Sister
		if sister:
			return sister
	return null


func _fire() -> void:
	var pellet: Projectile = PELLET_SCENE.instantiate()
	pellet.direction = Vector2(facing, 0)
	pellet.position = global_position + Vector2(muzzle_offset.x * facing, muzzle_offset.y)
	get_parent().add_child(pellet)
	_visual.play_fire()
	fired.emit(pellet)


func _set_facing(new_facing: int) -> void:
	facing = new_facing
	_visual.scale.x = facing


## Each sister's weakness (see the top).
func _weakness_multiplier(attack: StringName) -> int:
	if attack == &"smash":
		return smash_multiplier
	if attack == &"shuriken" and state == State.CHARGE:
		return shuriken_charge_multiplier
	if attack == &"dash" and is_dazed():
		return dash_daze_multiplier
	return 1


## A shuriken in the charging cannon jams it: no volley this time.
func _on_weakness(attack: StringName) -> void:
	if attack == &"shuriken":
		_visual.charge = 0.0
		_rest(rest_time_now())


func _burst_color() -> Color:
	return _visual.eye_color
