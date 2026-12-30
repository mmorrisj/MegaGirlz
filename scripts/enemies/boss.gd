class_name Boss
extends CharacterBody2D
## What every boss has in common, so a BossArena can run any of them: it
## sleeps until start_fight(), reset_fight() puts it back for another
## attempt, and `defeated` says it is over. Also the shared reaction to
## being hit, including the bigger one for a weakness.
##
## A boss needs a HealthComponent child named Health. It connects its
## hurtboxes with watch_hurtbox() and overrides _weakness_multiplier().

## Emitted when its health runs out, just before it disappears.
signal defeated
## Emitted when a sister hits one of its weaknesses (attack: Hitbox.attack).
signal weak_point_hit(attack: StringName)

const WEAK_SPARK_SCENE: PackedScene = preload("res://scenes/vfx/impact_spark.tscn")

@export_group("When hit")
@export var hit_stop_time: float = 0.05
@export_range(0.0, 1.0) var hit_shake: float = 0.15
@export var weak_hit_stop_time: float = 0.12
@export var defeat_stop_time: float = 0.3
@export_range(0.0, 1.0) var defeat_shake: float = 0.9

## Set by the damage filter for _on_hit, which runs right after it.
var _weak_attack: StringName = &""

@onready var _health: HealthComponent = $Health


func _ready() -> void:
	_health.died.connect(_on_died)


func get_health() -> HealthComponent:
	return _health


## Below half health bosses fight harder.
func is_angry() -> bool:
	return _health.health * 2 <= _health.max_health


## Wakes it up. Override.
func start_fight() -> void:
	pass


## Back to where it started, asleep and at full health. Override.
func reset_fight() -> void:
	pass


## True until the fight starts: hits are ignored. Override.
func is_dormant() -> bool:
	return false


func watch_hurtbox(hurtbox: Hurtbox) -> void:
	hurtbox.hit.connect(_on_hit)
	hurtbox.guard = is_dormant
	hurtbox.damage_filter = _apply_weaknesses


## How many times over this attack hurts right now; above 1 is a weakness.
## Override.
func _weakness_multiplier(_attack: StringName) -> int:
	return 1


## What else a weakness hit does (e.g. interrupt an attack). Override.
func _on_weakness(_attack: StringName) -> void:
	pass


## Where a weakness hit's sparks fly from. Override if not its center.
func _spark_point(_from: Vector2) -> Vector2:
	return global_position


## Color of the burst when it is destroyed. Override.
func _burst_color() -> Color:
	return Color.WHITE


## The Hurtbox's damage_filter.
func _apply_weaknesses(damage: int, attack: StringName) -> int:
	if attack == CannonArm.ATTACK:
		# A gadget helps, but never beats finding the weakness.
		_weak_attack = &""
		return 1
	var multiplier: int = _weakness_multiplier(attack)
	_weak_attack = attack if multiplier > 1 else &""
	return damage * multiplier


func _on_hit(_damage: int, from: Vector2, _attack: StringName) -> void:
	ShakeCamera.shake(get_tree(), hit_shake)
	if _weak_attack.is_empty():
		HitStop.freeze(get_tree(), hit_stop_time)
		return
	var attack: StringName = _weak_attack
	_weak_attack = &""
	var spark: CPUParticles2D = WEAK_SPARK_SCENE.instantiate()
	spark.color = Color(3.0, 3.0, 3.0)
	spark.amount = 24
	get_parent().add_child(spark)
	spark.global_position = _spark_point(from)
	_on_weakness(attack)
	weak_point_hit.emit(attack)
	HitStop.freeze(get_tree(), weak_hit_stop_time)


func _on_died() -> void:
	HitStop.freeze(get_tree(), defeat_stop_time)
	EnemyDefeat.burst(self, _burst_color(), 0.0, defeat_shake)
	defeated.emit()
	queue_free()
