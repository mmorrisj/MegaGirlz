class_name TurretBot
extends CharacterBody2D
## Second enemy: a stationary cannon robot. When the active sister comes into
## range with a clear line of sight, it turns to face her and charges for a
## moment (its eye brightens: a warning to dodge), then fires a slow pellet
## straight ahead and cools down before the next shot. Touching it hurts too.

signal fired(pellet: Projectile)
## Emitted just before it disappears.
signal destroyed

const PELLET_SCENE: PackedScene = preload("res://scenes/projectiles/energy_pellet.tscn")

@export var gravity: float = 900.0
## Seconds of warning between spotting her and firing.
@export var charge_time: float = 0.5
## Seconds between a shot and the next charge.
@export var cooldown: float = 1.6
## Where the pellet leaves the barrel, relative to its center, facing right.
@export var muzzle_offset: Vector2 = Vector2(10, -3)
## 1 = facing right, -1 = left.
@export var facing: int = -1

@export_group("When hit")
@export var hit_stop_time: float = 0.06
@export_range(0.0, 1.0) var hit_shake: float = 0.25
@export_range(0.0, 1.0) var death_shake: float = 0.4
## Chance it leaves a health pickup when destroyed.
@export_range(0.0, 1.0) var drop_chance: float = 0.3

## Seconds left charging, or -1 when not charging.
var _charge_left: float = -1.0
var _cooldown_left: float = 0.0

@onready var _health: HealthComponent = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _sight: Area2D = $Sight
@onready var _visual: TurretBotVisual = $Visual


func _ready() -> void:
	_hurtbox.hit.connect(_on_hit)
	_health.died.connect(_on_died)
	_set_facing(facing)


func get_health() -> HealthComponent:
	return _health


func is_charging() -> bool:
	return _charge_left >= 0.0


func _physics_process(delta: float) -> void:
	velocity = Vector2(0.0, velocity.y + gravity * delta)
	move_and_slide()
	_cooldown_left -= delta
	if is_charging():
		_charge_left -= delta
		if _charge_left < 0.0:
			_fire()
	elif _cooldown_left <= 0.0:
		var target: Sister = _find_target()
		if target:
			# Commit to a direction when the charge starts, so it can be dodged.
			_set_facing(1 if target.global_position.x > global_position.x else -1)
			_charge_left = charge_time
	_visual.charge = 1.0 - _charge_left / charge_time if is_charging() else 0.0


## The active sister, if she is in its sight area with nothing in between.
## Off-stage sisters have their collision off, so they are never seen.
func _find_target() -> Sister:
	for body in _sight.get_overlapping_bodies():
		var sister := body as Sister
		if sister and _can_see(sister.global_position):
			return sister
	return null


func _can_see(target: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, target, 1)  # world
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _fire() -> void:
	var pellet: Projectile = PELLET_SCENE.instantiate()
	pellet.direction = Vector2(facing, 0)
	pellet.position = global_position + Vector2(muzzle_offset.x * facing, muzzle_offset.y)
	get_parent().add_child(pellet)
	_cooldown_left = cooldown
	fired.emit(pellet)


func _set_facing(new_facing: int) -> void:
	facing = new_facing
	_visual.scale.x = facing


func _on_hit(_damage: int, _from: Vector2, _attack: StringName) -> void:
	HitStop.freeze(get_tree(), hit_stop_time)
	ShakeCamera.shake(get_tree(), hit_shake)


func _on_died() -> void:
	EnemyDefeat.burst(self, _visual.eye_color, drop_chance, death_shake)
	destroyed.emit()
	queue_free()
