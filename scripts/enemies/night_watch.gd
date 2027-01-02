class_name NightWatch
extends Boss
## Boss of the Old Works: the robot that kept them, still on duty. It sees only
## by its one lamp, so she decides when a turn begins:
## - Search: it walks across the hall, its lamp sweeping the floor ahead. Seen
##   for a moment, the light locks and turns red. Hit in the back, it turns
##   round to look.
## - Charge: it runs at her and on to the wall, or into a crate if she is behind
##   one. Either way it is dizzy after that, much longer after a crate.
## - Flare: finding nobody in two sweeps, it goes to a wall and its lamp swells
##   until everything in the light is burned. The crates' shadows are safe.
## Below half health it charges twice, and warns for less time.
##
## Each sister has an answer:
## - Gigi: a dash through its legs while it charges trips it.
## - Evie: a star into the batteries on its back while it hasn't seen her.
## - Lucy: a smash on its hanging head while it is dizzy.
## - Hush: her silence, close by, puts the swelling lamp out. Bosses don't stop
##   (it has no Stoppable), but it hears her.
##
## It isn't destroyed: Dirge's mark goes out, it kneels, and its lamp shows the
## way on. Its origin is the middle of its feet, on the ground.

signal spotted
signal charged
signal crashed
signal flare_started
signal flared
signal flare_silenced

enum State { DORMANT, WAKING, SEARCH, LOCK, CHARGE, TO_WALL, FLARE, DIZZY, BEATEN }

@export var crates: Array[LiftingCover] = []
## 1 = facing right, -1 = left.
@export var facing: int = -1
## The hall: the light fills it, and it keeps its feet this far from the walls.
@export var hall: Rect2 = Rect2(0, 0, 416, 192)
@export var wall_margin: float = 30.0

@export_group("Search")
@export var wake_time: float = 0.7
@export var walk_speed: float = 46.0
## Seconds for the light to go out and back once.
@export var sweep_time: float = 2.4
## Where the light meets the floor, from the lamp: nearest and farthest.
@export var sweep_near: float = 26.0
@export var sweep_far: float = 250.0
@export var sweeps: int = 2
## Seconds in the light before she counts as seen.
@export var grace_time: float = 0.25

@export_group("Charge")
@export var lock_time: float = 0.7
@export var angry_lock_time: float = 0.5
@export var charge_speed: float = 260.0
## Half its width where it runs into things.
@export var front: float = 26.0
## Seconds after an opening before touching it hurts again, to get clear.
@export var wake_grace: float = 0.5

@export_group("Flare")
@export var flare_time: float = 1.8
@export var angry_flare_time: float = 1.4
@export var to_wall_speed: float = 90.0

@export_group("Openings")
@export var crate_dizzy_time: float = 2.5
@export var wall_dizzy_time: float = 1.0
@export var flare_rest_time: float = 1.2

@export_group("Weaknesses")
## Gigi's dash while it charges.
@export var dash_multiplier: int = 3
## Evie's star in its back while it searches.
@export var shuriken_multiplier: int = 2
## Lucy's smash while it is dizzy.
@export var smash_multiplier: int = 3
## Hush's hits after she put its lamp out.
@export var silence_multiplier: int = 2

@export_group("Beaten")
@export var kneel_time: float = 0.9
@export var warm_color: Color = Color(1.9, 1.3, 0.6)
## What its lamp shows her then: the door, in the level.
@export var way_on: Vector2 = Vector2.ZERO

var state: State = State.DORMANT

var _state_left: float = 0.0
var _home: Vector2
var _home_facing: int = -1
var _sweeps_done: int = 0
var _lit_time: float = 0.0
var _charges_left: int = 0
## The opening after Hush's silence.
var _silenced: bool = false
## Seconds before touching it hurts.
var _harmless_left: float = 0.0

@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _contact: Hitbox = $ContactHitbox
@onready var _sight: Area2D = $Sight
@onready var _visual: NightWatchVisual = $Visual
@onready var _lamp: Searchlight = $Lamp
@onready var _flare: WatchFlare = $Flare


func _ready() -> void:
	super()
	_home = global_position
	_home_facing = facing
	add_to_group(SilenceRing.HEARS)
	watch_hurtbox(_hurtbox)
	_lamp.period = sweep_time
	_lamp.floor_y = global_position.y
	_flare.crates = crates
	_flare.hall = hall
	reset_fight()


func is_dormant() -> bool:
	return state == State.DORMANT or state == State.BEATEN


func is_dizzy() -> bool:
	return state == State.DIZZY


func start_fight() -> void:
	if state != State.DORMANT:
		return
	state = State.WAKING
	_state_left = wake_time
	_visual.pose = &"rise"


## Back to where it started, asleep and at full health, both crates down.
func reset_fight() -> void:
	state = State.DORMANT
	global_position = _home
	_set_facing(_home_facing)
	_health.restore()
	_visual.pose = &"kneel"
	_visual.show_mark(true)
	_put_out()
	_flare.stop()
	_restore_crates()
	_silenced = false
	_harmless_left = 0.0
	_contact.set_deferred(&"monitoring", false)


func _restore_crates() -> void:
	for crate in crates:
		crate.restore()


func _put_out() -> void:
	_lamp.go_out()
	_visual.lamp = _visual.dark_color


func _physics_process(delta: float) -> void:
	_state_left -= delta
	if _harmless_left > 0.0:
		_harmless_left -= delta
		if _harmless_left <= 0.0:
			_contact.monitoring = true
	var target: Sister = _find_target()
	for crate in crates:
		crate.set_hiding(target != null and crate.hides(target.global_position))
	match state:
		State.WAKING:
			if _state_left <= 0.0:
				_start_search(facing)
		State.SEARCH:
			_search(target, delta)
		State.LOCK:
			if _state_left <= 0.0:
				state = State.CHARGE
				_visual.pose = &"charge"
				charged.emit()
		State.CHARGE:
			_charge(target, delta)
		State.TO_WALL:
			_walk(to_wall_speed * delta)
			if _at_wall():
				_start_flare()
		State.FLARE:
			_swell()
		State.DIZZY:
			if _state_left <= 0.0:
				_silenced = false
				_restore_crates()
				# Up again, looking for her where there is more room to look.
				_start_search(1 if global_position.x < hall.get_center().x else -1)
	_follow_lens()


func _follow_lens() -> void:
	_lamp.position = _visual.get_lens()
	_flare.source = _lamp.global_position


func _set_facing(new_facing: int) -> void:
	facing = new_facing
	_visual.scale.x = facing


## A step the way it faces, as far as the wall.
func _walk(distance: float) -> void:
	global_position.x = clampf(global_position.x + facing * distance, hall.position.x + wall_margin, hall.end.x - wall_margin)


func _at_wall() -> bool:
	var end: float = hall.end.x - wall_margin if facing > 0 else hall.position.x + wall_margin
	return absf(global_position.x - end) < 1.0


## The active sister, if she is in the hall. Off-stage sisters have their
## collision off, so they are never seen.
func _find_target() -> Sister:
	for body in _sight.get_overlapping_bodies():
		var sister := body as Sister
		if sister:
			return sister
	return null


# --- Searching

func _start_search(way: int) -> void:
	_sweeps_done = 0
	_harmless_left = wake_grace
	_charges_left = 2 if is_angry() else 1
	_start_sweep(way)


func _start_sweep(way: int) -> void:
	state = State.SEARCH
	_state_left = sweep_time
	_lit_time = 0.0
	_set_facing(way)
	_visual.pose = &"walk"
	_visual.lamp = _visual.lamp_color
	_follow_lens()
	var drop: float = -_lamp.position.y
	_lamp.sweep(Vector2(facing * sweep_near, drop), Vector2(facing * sweep_far, drop))
	_lamp.light_up()


func _search(target: Sister, delta: float) -> void:
	_walk(walk_speed * delta)
	if target and _sees(target):
		_lit_time += delta
	else:
		_lit_time = 0.0
	_lamp.suspicion = clampf(_lit_time / grace_time, 0.0, 1.0)
	_visual.lamp = _visual.lamp_color.lerp(_visual.alarm_color, _lamp.suspicion)
	if _lit_time >= grace_time:
		_lock_on(target)
	elif _state_left <= 0.0:
		_sweeps_done += 1
		if _sweeps_done < sweeps:
			_start_sweep(facing)
		else:
			_go_to_wall()


func _sees(sister: Sister) -> bool:
	var hidden: bool = crates.any(func(crate: LiftingCover) -> bool: return crate.hides(sister.global_position))
	return not hidden and _lamp.sees(SearchlightYard.get_box(sister))


# --- Charging

func _lock_on(target: Sister) -> void:
	state = State.LOCK
	_state_left = angry_lock_time if is_angry() else lock_time
	_charges_left -= 1
	_set_facing(1 if target.global_position.x > global_position.x else -1)
	_visual.pose = &"lock"
	_visual.lamp = _visual.alarm_color
	_follow_lens()
	_lamp.light_up()
	_lamp.suspicion = 1.0
	var at := Vector2(target.global_position.x - _lamp.global_position.x, -_lamp.position.y)
	_lamp.sweep(at, at)
	spotted.emit()


func _charge(target: Sister, delta: float) -> void:
	_walk(charge_speed * delta)
	for crate in crates:
		if target and crate.hides(target.global_position) and _reaches(crate):
			crate.lift()
			_get_dizzy(crate_dizzy_time)
			crashed.emit()
			return
	if not _at_wall():
		return
	crashed.emit()
	if _charges_left > 0 and target:
		_lock_on(target)
	else:
		_get_dizzy(wall_dizzy_time)


## Its front is at the crate's near side.
func _reaches(crate: LiftingCover) -> bool:
	var box: Rect2 = crate.get_box()
	var to_near: float = (box.position.x - global_position.x) if facing > 0 else (global_position.x - box.end.x)
	return to_near <= front and to_near > -box.size.x


# --- The flare

func _go_to_wall() -> void:
	state = State.TO_WALL
	_put_out()
	_visual.pose = &"walk"
	_set_facing(-1 if global_position.x < hall.get_center().x else 1)


func _start_flare() -> void:
	state = State.FLARE
	_state_left = _get_flare_time()
	_set_facing(-facing)
	_visual.pose = &"flare"
	flare_started.emit()


func _get_flare_time() -> float:
	return angry_flare_time if is_angry() else flare_time


func _swell() -> void:
	var full: float = 1.0 - maxf(_state_left, 0.0) / _get_flare_time()
	_flare.swelling = full
	_visual.lamp = _visual.dark_color.lerp(_visual.lamp_color, full)
	if _state_left > 0.0:
		return
	_flare.burn()
	flared.emit()
	var target: Sister = _find_target()
	if target and not _flare.is_safe(SearchlightYard.get_box(target)):
		target.get_hurtbox().receive_hit(1, _lamp.global_position)
	_get_dizzy(flare_rest_time)


## Hush's silence has spread to `radius` around `center` (see SilenceRing).
func hear_silence(center: Vector2, radius: float) -> void:
	if state != State.FLARE:
		return
	var body := Rect2(global_position + Vector2(-front, -110), Vector2(front * 2.0, 110))
	if center.distance_to(center.clamp(body.position, body.end)) > radius:
		return
	_flare.stop()
	_get_dizzy(crate_dizzy_time)
	_silenced = true
	flare_silenced.emit()


# --- Openings and hits

func _get_dizzy(seconds: float) -> void:
	state = State.DIZZY
	_state_left = seconds
	_visual.pose = &"dizzy"
	_put_out()
	# Safe to get close to.
	_harmless_left = 0.0
	_contact.set_deferred(&"monitoring", false)


func _weakness_multiplier(attack: StringName) -> int:
	if attack == &"dash" and state == State.CHARGE:
		return dash_multiplier
	if attack == &"smash" and is_dizzy():
		return smash_multiplier
	if attack == &"shuriken" and state == State.SEARCH and _is_she_behind():
		return shuriken_multiplier
	if _silenced and is_dizzy():
		var target: Sister = _find_target()
		if target and target.has_node(^"Silence"):
			return silence_multiplier
	return 1


func _on_weakness(attack: StringName) -> void:
	if attack == &"dash":
		_get_dizzy(crate_dizzy_time)


## Where she stands counts, not where the hit lands: a star thrown from right
## behind it starts inside it.
func _is_she_behind() -> bool:
	var target: Sister = _find_target()
	return target != null and (target.global_position.x - global_position.x) * facing < 0.0


## Something hit it in the back: who was that?
func _on_hit(damage: int, from: Vector2, attack: StringName) -> void:
	super(damage, from, attack)
	if state == State.SEARCH and _is_she_behind():
		_start_sweep(-facing)


func _spark_point(from: Vector2) -> Vector2:
	return from


func _burst_color() -> Color:
	return _visual.lamp_color


## Not destroyed: Dirge's mark goes out, it kneels, and its lamp comes back on,
## small and warm, to show the way on.
func _on_died() -> void:
	HitStop.freeze(get_tree(), defeat_stop_time)
	ShakeCamera.shake(get_tree(), defeat_shake)
	state = State.BEATEN
	_put_out()
	_flare.stop()
	# Nothing left to hide from.
	for crate in crates:
		crate.lift()
	_harmless_left = 0.0
	_contact.set_deferred(&"monitoring", false)
	_visual.show_mark(false)
	_visual.pose = &"kneel"
	_set_facing(1 if way_on.x > global_position.x else -1)
	defeated.emit()
	# Counts game time, so it holds while the game is paused.
	await get_tree().create_timer(kneel_time, false).timeout
	_visual.lamp = warm_color
	_lamp.light_color = warm_color
	_lamp.far_width = 40.0
	_lamp.light_up()
	_follow_lens()
	var at: Vector2 = way_on - _lamp.global_position
	_lamp.sweep(at, at)
