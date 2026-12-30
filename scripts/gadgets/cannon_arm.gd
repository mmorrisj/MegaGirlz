class_name CannonArm
extends Gadget
## Fires a big, slow shot straight ahead that goes on through whatever it
## destroys. One shot on screen at a time. The kick pushes her back a little.

## Hitbox.attack of its shots. Bosses take only 1 damage from it.
const ATTACK: StringName = &"cannon"
const SHOT_SCENE: PackedScene = preload("res://scenes/projectiles/cannon_shot.tscn")

@export var fire_sound: SfxRecipe = preload("res://assets/audio/sfx/cannon_fire.tres")
## How long she holds the firing pose.
@export var pose_time: float = 0.25
## Speed the kick pushes her back with, in px/s; it fades within a few pixels.
@export var kick_speed: float = 100.0
@export_range(0.0, 1.0) var fire_shake: float = 0.2
## Where the shot starts, relative to her sprite's parent, facing right.
@export var muzzle: Vector2 = Vector2(16, -7)

var _pose_left: float = 0.0
var _in_flight: int = 0


func _ready() -> void:
	super()
	add_sound(used, fire_sound)


func process_movement(delta: float) -> bool:
	_pose_left -= delta
	return super(delta)


func get_animation_override() -> StringName:
	return &"cannon_fire" if _is_busy() else &""


func cancel() -> void:
	_pose_left = 0.0
	super()


func _can_use() -> bool:
	return _in_flight == 0 and not _is_busy() and not body.is_attacking()


func _is_busy() -> bool:
	return _pose_left > 0.0


func _use() -> void:
	_pose_left = pose_time
	var shot: CannonShot = SHOT_SCENE.instantiate()
	shot.direction = Vector2(body.facing, 0)
	shot.color = body.signature_color
	# In the level, not on her: it keeps flying if she is swapped out.
	body.get_parent().add_child(shot)
	shot.global_position = (body.get_sprite().get_parent() as Node2D).to_global(muzzle)
	_in_flight += 1
	shot.tree_exited.connect(func() -> void: _in_flight -= 1)
	body.push_back(kick_speed)
	ShakeCamera.shake(get_tree(), fire_shake)
