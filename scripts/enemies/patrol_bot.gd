class_name PatrolBot
extends CharacterBody2D
## The first enemy: a small robot that walks back and forth, turning at
## walls and at ledges. A hit flashes it, freezes the game for a moment
## (hit-stop), and knocks it back; at zero health it bursts into sparks.
##
## Touching it hurts the active sister (its ContactHitbox).

## Emitted just before it disappears.
signal destroyed

const SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/props/health_pickup.tscn")

@export var walk_speed: float = 30.0
@export var gravity: float = 900.0
## 1 = walking right, -1 = left.
@export var direction: int = -1

@export_group("When hit")
@export var knockback_speed: float = 140.0
## How long it skids instead of walking after a hit.
@export var stun_time: float = 0.25
@export var hit_stop_time: float = 0.06
@export_range(0.0, 1.0) var hit_shake: float = 0.25
@export_range(0.0, 1.0) var death_shake: float = 0.4
## Chance it leaves a health pickup when destroyed.
@export_range(0.0, 1.0) var drop_chance: float = 0.3

var _stun_left: float = 0.0

@onready var _health: HealthComponent = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _ledge_check: RayCast2D = $LedgeCheck
@onready var _visual: PatrolBotVisual = $Visual


func _ready() -> void:
	_hurtbox.hit.connect(_on_hit)
	_health.died.connect(_on_died)
	_set_direction(direction)


func get_health() -> HealthComponent:
	return _health


func _physics_process(delta: float) -> void:
	velocity.y += gravity * delta
	if _stun_left > 0.0:
		_stun_left -= delta
		velocity.x = move_toward(velocity.x, 0.0, knockback_speed * 4.0 * delta)
	else:
		if is_on_floor() and (_facing_wall() or not _ledge_check.is_colliding()):
			_set_direction(-direction)
		velocity.x = direction * walk_speed
	_visual.walking = _stun_left <= 0.0 and walk_speed > 0.0
	move_and_slide()


func _facing_wall() -> bool:
	return is_on_wall() and get_wall_normal().x * direction < 0.0


func _set_direction(new_direction: int) -> void:
	direction = new_direction
	_visual.scale.x = direction
	_ledge_check.position.x = absf(_ledge_check.position.x) * direction


func _on_hit(_damage: int, from: Vector2) -> void:
	var away: float = signf(global_position.x - from.x)
	velocity.x = (away if away != 0.0 else float(-direction)) * knockback_speed
	_stun_left = stun_time
	HitStop.freeze(get_tree(), hit_stop_time)
	ShakeCamera.shake(get_tree(), hit_shake)


func _on_died() -> void:
	var spark: CPUParticles2D = SPARK_SCENE.instantiate()
	spark.color = _visual.eye_color
	spark.amount = 16
	get_parent().add_child(spark)
	spark.global_position = global_position
	ShakeCamera.shake(get_tree(), death_shake)
	if randf() < drop_chance:
		var pickup: HealthPickup = PICKUP_SCENE.instantiate()
		pickup.position = global_position + Vector2(0, -4)
		# Deferred: adding an Area2D during a physics callback is not allowed.
		get_parent().add_child.call_deferred(pickup)
	destroyed.emit()
	queue_free()
