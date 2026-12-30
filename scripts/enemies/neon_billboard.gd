class_name NeonBillboard
extends Boss
## Boss of Neon City: a masked face that jumps between three hanging
## screens. Only the lit screen can be hit. One turn:
## - Bolt: a thin beam follows the active sister, then locks; a bolt strikes
##   along it. Step out of the line.
## - Wave: on another screen, the roof below it glows, then a wave of light
##   runs along the roof both ways. Jump it, or stand on a lit sign.
## - Glitch: the face scrambles and its screen drops within a sword's reach
##   from the roof: the main chance to hit back.
## Below half health it gets angry: shorter warnings, and two bolts from two
## screens before the wave.
##
## Each sister has a weakness to exploit:
## - Gigi's rising slash (triple damage) and Evie's shuriken (double), while
##   it aims, also stop the bolt.
## - Lucy's smash does triple damage to the dropped screen and sends it back
##   up (so once per drop).
##
## Only the bolt and the waves hurt; touching a screen never does.
##
## Its origin is the middle screen's place. It doesn't move or collide; its
## screens do the moving.

## Emitted when a warning starts, before a bolt or a wave.
signal warned
signal struck
signal wave_sent
## Emitted when the face scrambles and its screen starts to drop.
signal glitched

enum State { DORMANT, HOP, AIM, LOCKED, BOLT, WAVE_WARN, DROP, GLITCH, RISE }

const WAVE_SCENE: PackedScene = preload("res://scenes/projectiles/light_wave.tscn")

@export_group("Arena")
## Distance from where the screens hang down to the roof.
@export var roof_depth: float = 124.0
## Half the width of the roof it fights over.
@export var reach: float = 188.0

@export_group("Pacing")
## The dark pause while it jumps to another screen.
@export var hop_time: float = 0.5
@export var aim_time: float = 1.0
## From the beam locking to the bolt: the time to step aside.
@export var lock_time: float = 0.5
@export var angry_lock_time: float = 0.35
@export var bolt_time: float = 0.2
@export var angry_bolt_count: int = 2
@export var wave_warn_time: float = 0.8
@export var angry_wave_warn_time: float = 0.55
@export var glitch_time: float = 2.2

@export_group("Attacks")
@export var bolt_width: float = 14.0
@export_range(0.0, 1.0) var bolt_shake: float = 0.35
## How far a glitching screen drops, and how fast it moves.
@export var drop_distance: float = 72.0
@export var drop_speed: float = 160.0

@export_group("Weaknesses")
@export var rising_slash_multiplier: int = 3
@export var shuriken_multiplier: int = 2
@export var smash_multiplier: int = 3

@export_group("Colors")
## Above 1.0 so the face glows with HDR glow.
@export var calm_color: Color = Color(1.7, 0.45, 1.0)
@export var aim_color: Color = Color(2.0, 0.4, 0.55)
@export var wave_color: Color = Color(2.0, 1.1, 0.4)
@export var glitch_color: Color = Color(0.7, 1.6, 1.9)

var state: State = State.DORMANT

var _state_left: float = 0.0
var _bolts_left: int = 0
var _screen: BillboardScreen = null
## Where the bolt will strike, from this node.
var _aim_end: Vector2 = Vector2.ZERO
var _waves: Array[LightWave] = []
var _bolt_shape := RectangleShape2D.new()

@onready var _screens: Array[BillboardScreen] = [$ScreenLeft, $ScreenMiddle, $ScreenRight]
@onready var _beam: Line2D = $Beam
@onready var _bolt: Line2D = $Bolt
@onready var _bolt_hitbox: Hitbox = $BoltHitbox
@onready var _roof_glow: Line2D = $RoofGlow
@onready var _sight: Area2D = $Sight
@onready var _hit_player: SfxPlayer = $Sounds/Hit


func _ready() -> void:
	super()
	for screen in _screens:
		watch_hurtbox(screen.get_hurtbox())
		screen.get_hurtbox().health = _health
		screen.get_hurtbox().guard = _ignores_hits.bind(screen)
	($BoltHitbox/CollisionShape2D as CollisionShape2D).shape = _bolt_shape
	_hide_attacks()


func is_dormant() -> bool:
	return state == State.DORMANT


## The screen its face is on, or null while it is between screens.
func get_lit_screen() -> BillboardScreen:
	return _screen if _screen and _screen.is_lit() else null


func get_screens() -> Array[BillboardScreen]:
	return _screens


## Where the beam points, in global coordinates.
func get_aim_end() -> Vector2:
	return to_global(_aim_end)


func start_fight() -> void:
	if state == State.DORMANT:
		_begin_turn()


func reset_fight() -> void:
	state = State.DORMANT
	_screen = null
	for screen in _screens:
		screen.position.y = 0.0
		screen.go_dark()
	_hide_attacks()
	_clear_waves()
	_health.restore()


func _physics_process(delta: float) -> void:
	if state == State.DORMANT:
		return
	_state_left -= delta
	match state:
		State.HOP:
			if _state_left <= 0.0:
				_light_up()
		State.AIM:
			_follow_with_beam()
			_screen.charge = 1.0 - maxf(_state_left, 0.0) / aim_time
			if _state_left <= 0.0:
				_lock()
		State.LOCKED:
			if _state_left <= 0.0:
				_strike()
		State.BOLT:
			_bolt.modulate.a = maxf(_state_left, 0.0) / bolt_time
			if _state_left <= 0.0:
				_hop()
		State.WAVE_WARN:
			_screen.charge = 1.0 - maxf(_state_left, 0.0) / wave_warn_time_now()
			_roof_glow.modulate.a = _screen.charge
			if _state_left <= 0.0:
				_send_waves()
		State.DROP:
			if _move_screen(drop_distance, delta):
				state = State.GLITCH
				_state_left = glitch_time
		State.GLITCH:
			if _state_left <= 0.0:
				_rise()
		State.RISE:
			if _move_screen(0.0, delta):
				_begin_turn()


func lock_time_now() -> float:
	return angry_lock_time if is_angry() else lock_time


func wave_warn_time_now() -> float:
	return angry_wave_warn_time if is_angry() else wave_warn_time


func _begin_turn() -> void:
	_bolts_left = angry_bolt_count if is_angry() else 1
	_hop()


func _hop() -> void:
	state = State.HOP
	_state_left = hop_time
	_hide_attacks()
	if _screen:
		_screen.go_dark()


## Shows its face on the screen nearest her, never the same one twice.
func _light_up() -> void:
	var target: Sister = _find_target()
	var x: float = to_local(target.global_position).x if target else 0.0
	var next: BillboardScreen = null
	for screen in _screens:
		if screen != _screen and (next == null or absf(screen.position.x - x) < absf(next.position.x - x)):
			next = screen
	_screen = next
	if _bolts_left > 0:
		_bolts_left -= 1
		state = State.AIM
		_state_left = aim_time
		_screen.show_face(&"aim", aim_color)
		_follow_with_beam()
		_beam.width = 2.0
		_beam.default_color = Color(aim_color, 0.6)
		_beam.show()
	else:
		state = State.WAVE_WARN
		_state_left = wave_warn_time_now()
		_screen.show_face(&"wave", wave_color)
		_roof_glow.position = Vector2(_screen.position.x, roof_depth)
		_roof_glow.modulate.a = 0.0
		_roof_glow.show()
	warned.emit()


## Points the beam through her, on to the roof or the edge of the arena.
func _follow_with_beam() -> void:
	var from: Vector2 = _screen.get_muzzle()
	var target: Sister = _find_target()
	var through: Vector2 = to_local(target.global_position) if target else _aim_end
	var direction := Vector2(through.x - from.x, maxf(through.y - from.y, 8.0))
	var length: float = (roof_depth - from.y) / direction.y
	if not is_zero_approx(direction.x):
		length = minf(length, (signf(direction.x) * reach - from.x) / direction.x)
	_aim_end = from + direction * length
	_beam.points = PackedVector2Array([from, _aim_end])


func _lock() -> void:
	state = State.LOCKED
	_state_left = lock_time_now()
	_beam.width = 4.0
	_beam.default_color = Color(aim_color, 1.0)


func _strike() -> void:
	state = State.BOLT
	_state_left = bolt_time
	_beam.hide()
	_screen.show_face(&"fire", aim_color)
	var from: Vector2 = _screen.get_muzzle()
	_bolt.points = PackedVector2Array([from, _aim_end])
	_bolt.modulate.a = 1.0
	_bolt.show()
	_bolt_shape.size = Vector2(from.distance_to(_aim_end), bolt_width)
	_bolt_hitbox.position = (from + _aim_end) / 2.0
	_bolt_hitbox.rotation = from.angle_to_point(_aim_end)
	_bolt_hitbox.set_deferred(&"monitoring", true)
	ShakeCamera.shake(get_tree(), bolt_shake)
	struck.emit()


func _send_waves() -> void:
	_roof_glow.hide()
	_clear_waves()
	for side: float in [-1.0, 1.0]:
		var wave: LightWave = WAVE_SCENE.instantiate()
		wave.direction = side
		wave.end_x = global_position.x + side * reach
		wave.color = wave_color
		get_parent().add_child(wave)
		wave.global_position = to_global(Vector2(_screen.position.x + side * 10.0, roof_depth))
		_waves.append(wave)
	wave_sent.emit()
	state = State.DROP
	_screen.show_face(&"glitch", glitch_color)
	glitched.emit()


func _rise() -> void:
	state = State.RISE
	_screen.show_face(&"idle", calm_color)


## Moves the lit screen toward `y`. True once it is there.
func _move_screen(y: float, delta: float) -> bool:
	_screen.position.y = move_toward(_screen.position.y, y, drop_speed * delta)
	return is_equal_approx(_screen.position.y, y)


func _hide_attacks() -> void:
	_beam.hide()
	_bolt.hide()
	_roof_glow.hide()
	_bolt_hitbox.set_deferred(&"monitoring", false)


func _clear_waves() -> void:
	for wave in _waves:
		if is_instance_valid(wave):
			wave.queue_free()
	_waves.clear()


func _ignores_hits(screen: BillboardScreen) -> bool:
	return is_dormant() or not screen.is_lit()


## The active sister, if she is in the arena. Off-stage sisters have their
## collision off, so they are never seen.
func _find_target() -> Sister:
	for body in _sight.get_overlapping_bodies():
		var sister := body as Sister
		if sister:
			return sister
	return null


func _is_aiming() -> bool:
	return state == State.AIM or state == State.LOCKED


func _weakness_multiplier(attack: StringName) -> int:
	if _is_aiming() and attack == &"rising_slash":
		return rising_slash_multiplier
	if _is_aiming() and attack == &"shuriken":
		return shuriken_multiplier
	if (state == State.DROP or state == State.GLITCH) and attack == &"smash":
		return smash_multiplier
	return 1


func _on_weakness(attack: StringName) -> void:
	if attack == &"smash":
		_rise()
	else:
		_hop()


func _on_hit(damage: int, from: Vector2, attack: StringName) -> void:
	_screen.flash()
	_hit_player.play()
	super(damage, from, attack)


func _spark_point(_from: Vector2) -> Vector2:
	return _screen.global_position


func _burst_color() -> Color:
	return calm_color


func _on_died() -> void:
	_clear_waves()
	for screen in _screens:
		EnemyDefeat.burst(screen, calm_color, 0.0, 0.0)
	super()
