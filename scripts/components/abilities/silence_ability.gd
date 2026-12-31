class_name SilenceAbility
extends SisterAbility
## Hush: a ring of quiet on the ability button. Small robots, shots and
## moving ledges it reaches stop for a moment (see Stoppable). She plants her
## feet for it on the ground; in the air she keeps moving. Her glow is dim
## until she can do it again.

## Emitted when she calls for silence.
signal silenced

@export var sound: SfxRecipe = preload("res://assets/audio/sfx/silence.tres")
## How far the ring reaches from her center.
@export var reach: float = 64.0
## Seconds things stay stopped.
@export var stop_time: float = 2.0
## Seconds from one silence to the next. Also counts while she is off stage.
@export var cooldown: float = 3.0
## Seconds she holds a finger to her lips.
@export var pose_time: float = 0.35
## Her visor and chest core while she can't do it yet.
@export_range(0.0, 1.0) var resting_glow: float = 0.3

var _pose_left: float = 0.0
var _rest: SceneTreeTimer = null


func _ready() -> void:
	super()
	add_sound(silenced, sound)


func is_ready() -> bool:
	return _rest == null or _rest.time_left <= 0.0


func process_movement(delta: float) -> bool:
	_pose_left -= delta
	var input: PlayerInput = body.input
	if input and input.is_ability_just_pressed() and is_ready():
		_call_for_silence()
	body.set_glow_strength(1.0 if is_ready() else resting_glow)
	if _pose_left <= 0.0 or not body.is_on_floor():
		return false
	if input and input.is_jump_just_pressed():
		_pose_left = 0.0
		return false
	# A little downward speed keeps her on a ledge that is going down.
	body.velocity = Vector2(0.0, 10.0)
	return true


func get_animation_override() -> StringName:
	return &"silence" if _pose_left > 0.0 else &""


func cancel() -> void:
	_pose_left = 0.0


func _call_for_silence() -> void:
	_pose_left = pose_time
	# Game time, so it holds while the game is paused.
	_rest = get_tree().create_timer(cooldown, false, true)
	var ring := SilenceRing.new()
	ring.color = body.signature_color
	ring.reach = reach
	ring.stop_time = stop_time
	ring.position = body.position
	body.get_parent().add_child(ring)
	silenced.emit()
