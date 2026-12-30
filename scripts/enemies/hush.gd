class_name Hush
extends Boss
## The last boss: the sister Dr. Vale built first. She fights in the styles of
## the other three; a beam and an outline in that sister's color show which,
## and each style has its own pose. Never the same style twice in a row.
## - Gigi: crouches with her sword back, then dashes across the floor (jump
##   over her) and skids at the far side.
## - Evie: raises her arm while three faint lines show where her stars will
##   fly (stand between them), then is out of stars.
## - Lucy: leaps while a marker on the floor shows where she will smash down
##   (move away, jump the short wave), then her sword is stuck.
## Below half health her mask cracks, she warns for less time, and links two
## styles before she rests.
##
## Any hit counts while she isn't in the middle of an attack. During an
## opening, the next sister's move hurts most: Evie's stars after Gigi's
## style, Lucy's smash after Evie's, Gigi's dash after Lucy's.
##
## Beaten, she isn't destroyed: she drops to one knee and her mask falls.

signal warned
signal dashed
signal threw
signal leapt
signal landed
signal mask_cracked
## Her mask is off and on the floor: the fight's last word.
signal unmasked

enum State { DORMANT, WARN, DASH, THROW, LEAP, PLUNGE, REST, BEATEN }
enum Style { GIGI, EVIE, LUCY }

const STAR_SCENE: PackedScene = preload("res://scenes/projectiles/hush_star.tscn")
const WAVE_SCENE: PackedScene = preload("res://scenes/projectiles/light_wave.tscn")
const SHOCKWAVE_SCENE: PackedScene = preload("res://scenes/vfx/shockwave.tscn")
## From her center to the floor.
const FEET: float = 20.0
const WARN_POSES: Dictionary[Style, StringName] = {
	Style.GIGI: &"dash_ready", Style.EVIE: &"star_ready", Style.LUCY: &"leap"}
const REST_POSES: Dictionary[Style, StringName] = {
	Style.GIGI: &"skid", Style.EVIE: &"spent", Style.LUCY: &"stuck"}
const COLORS: Dictionary[Style, Color] = {
	Style.GIGI: Color(0.2, 0.95, 1.0), Style.EVIE: Color(1.0, 0.3, 0.8), Style.LUCY: Color(1.0, 0.64, 0.0)}

@export var gravity: float = 900.0
## How far left and right of where she starts she may go.
@export var roam_left: float = 344.0
@export var roam_right: float = 52.0

@export_group("Pacing")
## Every attack is announced for this long; less below half health.
@export var warn_time: float = 0.7
@export var angry_warn_time: float = 0.5
## Styles she links before she rests, below half health.
@export var angry_links: int = 2

@export_group("Gigi's style")
@export var dash_speed: float = 330.0
@export var skid_time: float = 1.2
## With less room than this toward the sister, she dashes the other way.
@export var shortest_dash: float = 110.0

@export_group("Evie's style")
@export var throw_time: float = 0.3
@export var spent_time: float = 1.6
## Where the stars leave her hand, facing right.
@export var hand_offset: Vector2 = Vector2(14, -4)

@export_group("Lucy's style")
@export var leap_height: float = 112.0
@export var plunge_speed: float = 520.0
## How far the wave runs to each side.
@export var wave_reach: float = 64.0
@export var stuck_time: float = 1.6
@export_range(0.0, 1.0) var landing_shake: float = 0.5

@export_group("Weaknesses")
@export var shuriken_multiplier: int = 2
@export var smash_multiplier: int = 3
@export var dash_multiplier: int = 3

@export_group("Beaten")
## On one knee before the mask falls.
@export var kneel_time: float = 1.0

var state: State = State.DORMANT
var style: Style = Style.GIGI
## 1 = facing right, -1 = left.
var facing: int = -1

var _state_left: float = 0.0
var _links_left: int = 0
var _has_fought: bool = false
var _home: Vector2
var _leap_from: Vector2 = Vector2.ZERO
var _leap_to: Vector2 = Vector2.ZERO
var _ghost_left: float = 0.0
## Stars and waves still around, to clear for the next attempt.
var _shots: Array[Node] = []

@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _contact: Hitbox = $ContactHitbox
@onready var _sight: Area2D = $Sight
@onready var _visual: HushVisual = $Visual
@onready var _aim_lines: Node2D = $Visual/AimLines
@onready var _marker: Node2D = $Marker


func _ready() -> void:
	super()
	_home = global_position
	watch_hurtbox(_hurtbox)
	_hurtbox.guard = _ignores_hits
	_visual.mask_landed.connect(unmasked.emit)
	_set_facing(facing)
	_hide_warnings()


func is_dormant() -> bool:
	return state == State.DORMANT


func start_fight() -> void:
	if state == State.DORMANT:
		_begin_turn()


func reset_fight() -> void:
	state = State.DORMANT
	_has_fought = false
	_clear_shots()
	_hide_warnings()
	_contact.set_deferred(&"monitoring", false)
	global_position = _home
	velocity = Vector2.ZERO
	_set_facing(-1)
	_visual.reset()
	_health.restore()


func warn_time_now() -> float:
	return angry_warn_time if is_angry() else warn_time


## Open to a hit: the time to answer with the next sister.
func is_resting() -> bool:
	return state == State.REST


func _physics_process(delta: float) -> void:
	_state_left -= delta
	match state:
		State.LEAP:
			_rise_toward_mark()
			return
		State.DASH:
			velocity.x = facing * dash_speed
			_leave_ghosts(delta)
		_:
			velocity.x = 0.0
	velocity.y = plunge_speed if state == State.PLUNGE else velocity.y + gravity * delta
	move_and_slide()
	match state:
		State.WARN:
			if _state_left <= 0.0:
				_attack()
		State.DASH:
			if is_on_wall() or (global_position.x - _limit(facing)) * facing >= 0.0:
				_finish_attack(skid_time)
		State.THROW:
			if _state_left <= 0.0:
				_finish_attack(spent_time)
		State.PLUNGE:
			_leave_ghosts(delta)
			if is_on_floor():
				_land()
		State.REST:
			if _state_left <= 0.0:
				_begin_turn()


func _begin_turn() -> void:
	_links_left = angry_links if is_angry() else 1
	_next_style()


## Any style but the last one, announced.
func _next_style() -> void:
	var choices: Array[Style] = [Style.GIGI, Style.EVIE, Style.LUCY]
	if _has_fought:
		choices.erase(style)
	_has_fought = true
	_warn(choices.pick_random())


func _warn(next: Style) -> void:
	style = next
	_links_left -= 1
	_hide_warnings()
	_face_target()
	_visual.spent = false
	_visual.pose = WARN_POSES[style]
	_visual.take_style(COLORS[style])
	_state_left = warn_time_now()
	state = State.WARN
	match style:
		Style.GIGI:
			if absf(_limit(facing) - global_position.x) < shortest_dash:
				_set_facing(-facing)
		Style.EVIE:
			_aim_lines.show()
		Style.LUCY:
			_leap()
	warned.emit()


func _attack() -> void:
	_hide_warnings()
	if style == Style.GIGI:
		state = State.DASH
		_visual.pose = &"dash"
		_ghost_left = 0.0
		_contact.set_deferred(&"monitoring", true)
		dashed.emit()
	else:
		state = State.THROW
		_state_left = throw_time
		_visual.pose = &"star_throw"
		for direction: Vector2 in [Vector2(facing, 0), Vector2(facing, -1).normalized(), Vector2.UP]:
			_throw(direction)
		threw.emit()


func _throw(direction: Vector2) -> void:
	var star: Projectile = STAR_SCENE.instantiate()
	star.direction = direction
	star.modulate = COLORS[Style.EVIE] * 1.4
	(star.get_node("Light") as PointLight2D).color = COLORS[Style.EVIE]
	get_parent().add_child(star)
	star.global_position = global_position + Vector2(hand_offset.x * facing, hand_offset.y)
	_shots.append(star)


func _leap() -> void:
	state = State.LEAP
	var target: Sister = _find_target()
	var x: float = target.global_position.x if target else global_position.x
	_leap_from = global_position
	_leap_to = Vector2(clampf(x, _limit(-1), _limit(1)), _home.y - leap_height)
	_marker.global_position = Vector2(_leap_to.x, _home.y + FEET)
	_marker.show()
	leapt.emit()


## Fast at first, then she hangs over the mark. The marker opens as she does.
func _rise_toward_mark() -> void:
	var done: float = clampf(1.0 - _state_left / warn_time_now(), 0.0, 1.0)
	global_position = _leap_from.lerp(_leap_to, ease(minf(done / 0.75, 1.0), 0.45))
	_marker.scale.x = lerpf(0.3, 1.0, done)
	_visual.pose = &"leap" if done < 0.6 else &"hover"
	if _state_left <= 0.0:
		state = State.PLUNGE
		velocity = Vector2.ZERO
		_visual.pose = &"plunge"
		_ghost_left = 0.0
		_contact.set_deferred(&"monitoring", true)


func _land() -> void:
	_hide_warnings()
	ShakeCamera.shake(get_tree(), landing_shake)
	var feet: Vector2 = global_position + Vector2(0, FEET)
	var ring: Shockwave = SHOCKWAVE_SCENE.instantiate()
	ring.set_color(COLORS[Style.LUCY])
	get_parent().add_child(ring)
	ring.global_position = feet
	for side: float in [-1.0, 1.0]:
		var wave: LightWave = WAVE_SCENE.instantiate()
		wave.direction = side
		wave.end_x = clampf(feet.x + side * wave_reach, _limit(-1) - 12.0, _limit(1) + 12.0)
		wave.color = COLORS[Style.LUCY] * 1.8
		get_parent().add_child(wave)
		wave.global_position = feet + Vector2(side * 10.0, 0)
		_shots.append(wave)
	landed.emit()
	_finish_attack(stuck_time)


## On to the next link, or an opening.
func _finish_attack(rest_time: float) -> void:
	_contact.set_deferred(&"monitoring", false)
	velocity.x = 0.0
	if _links_left > 0:
		_next_style()
		return
	state = State.REST
	_state_left = rest_time
	_visual.pose = REST_POSES[style]
	_visual.spent = true


func _limit(side: int) -> float:
	return _home.x + (roam_right if side > 0 else -roam_left)


func _face_target() -> void:
	var target: Sister = _find_target()
	if target:
		_set_facing(1 if target.global_position.x > global_position.x else -1)


func _set_facing(new_facing: int) -> void:
	facing = new_facing
	_visual.scale.x = facing


func _leave_ghosts(delta: float) -> void:
	_ghost_left -= delta
	if _ghost_left <= 0.0:
		_ghost_left = 0.04
		Afterimage.spawn_from(self, _visual.get_body(), COLORS[style], 1.0, 0.2)


## The active sister, if she is in the arena. Off-stage sisters have their
## collision off, so they are never seen.
func _find_target() -> Sister:
	for body in _sight.get_overlapping_bodies():
		var sister := body as Sister
		if sister:
			return sister
	return null


func _hide_warnings() -> void:
	_aim_lines.hide()
	_marker.hide()


func _clear_shots() -> void:
	for shot: Variant in _shots:
		if is_instance_valid(shot):
			(shot as Node).queue_free()
	_shots.clear()


func _ignores_hits() -> bool:
	return state in [State.DORMANT, State.DASH, State.THROW, State.LEAP, State.PLUNGE, State.BEATEN]


func _weakness_multiplier(attack: StringName) -> int:
	if state != State.REST:
		return 1
	if style == Style.GIGI and attack == &"shuriken":
		return shuriken_multiplier
	if style == Style.EVIE and attack == &"smash":
		return smash_multiplier
	if style == Style.LUCY and attack == &"dash":
		return dash_multiplier
	return 1


func _on_hit(damage: int, from: Vector2, attack: StringName) -> void:
	super(damage, from, attack)
	# The hit is counted right after this.
	_crack_mask.call_deferred()


func _crack_mask() -> void:
	if is_angry() and not _visual.is_cracked() and state != State.BEATEN:
		_visual.set_cracked(true)
		mask_cracked.emit()


func _burst_color() -> Color:
	return _visual.calm_color


## Not destroyed, like the machines: she kneels, and the mask falls.
func _on_died() -> void:
	HitStop.freeze(get_tree(), defeat_stop_time)
	state = State.BEATEN
	velocity = Vector2.ZERO
	_clear_shots()
	_hide_warnings()
	_contact.set_deferred(&"monitoring", false)
	_visual.pose = &"kneel"
	defeated.emit()
	# Counts game time, so it holds while the game is paused.
	await get_tree().create_timer(kneel_time, false).timeout
	_visual.drop_mask()
