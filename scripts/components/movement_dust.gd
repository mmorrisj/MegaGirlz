class_name MovementDust
extends Node
## Kicks up dust at a sister's feet: a puff to each side when she lands
## (bigger after a longer fall) and one behind her when she starts running
## or turns around. Connect her landed and swapped_in signals.

@export var body: Sister
## Her feet, relative to her origin.
@export var feet_offset: Vector2 = Vector2(0, 18)

@export_group("Landing")
## Fall speed that kicks up the full puff.
@export var max_land_speed: float = 420.0
## Landings slower than this fraction of max_land_speed raise no dust.
@export_range(0.0, 1.0) var min_land_fraction: float = 0.4
## Specks to each side for a full puff.
@export var land_amount: int = 8
@export var land_speed: float = 70.0

@export_group("Running")
@export var run_amount: int = 9
@export var run_speed: float = 65.0

## The way she was running last tick: 1, -1, or 0.
var _direction: int = 0


## Runs after the sister each tick (children process after their parent), so
## it sees her latest velocity.
func _physics_process(_delta: float) -> void:
	var direction: int = _get_run_direction()
	if direction != 0 and direction != _direction:
		DustPuff.spawn(body.get_parent(), body.global_position + feet_offset,
			Vector2(-direction, -0.6), run_amount, run_speed)
	_direction = direction


func play_land(fall_speed: float) -> void:
	var strength: float = clampf(fall_speed / max_land_speed, 0.0, 1.0)
	if strength < min_land_fraction:
		return
	for side: float in [-1.0, 1.0]:
		DustPuff.spawn(body.get_parent(), body.global_position + feet_offset + Vector2(side * 4.0, 0),
			Vector2(side, -0.35), roundi(land_amount * strength), land_speed * strength)


## Taking over from a running sister is not a fresh start.
func sync() -> void:
	_direction = int(signf(body.velocity.x))


## Zero in the air, when standing still, and while an ability moves her: the
## dash and slide have effects of their own.
func _get_run_direction() -> int:
	if not body.is_on_floor() or body.is_stunned():
		return 0
	if not body.get_ability_animation().is_empty():
		return _direction
	return int(signf(body.velocity.x))
