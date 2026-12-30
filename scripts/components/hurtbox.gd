class_name Hurtbox
extends Area2D
## Where something can be hit. Hitboxes and projectiles call receive_hit();
## the hit goes to the linked HealthComponent. After a hit it ignores more
## hits for invulnerable_time, so one swing (whose hitbox stays live for
## several frames) counts once.

## from is where the hit came from, e.g. for knockback; attack names the
## attack (Hitbox.attack), and damage is after damage_filter.
signal hit(damage: int, from: Vector2, attack: StringName)
## A shield stopped an attack coming from `from` (see blocker).
signal blocked(from: Vector2, attack: StringName)

@export var health: HealthComponent
@export var invulnerable_time: float = 0.25

## Optional check the owner sets; while it returns true, hits are ignored
## (e.g. a sister's smash or slide).
var guard: Callable
## Optional damage rule the owner sets: func(damage: int, attack: StringName)
## -> int. Weaknesses and resistances live here (e.g. a boss that takes
## triple damage from a smash).
var damage_filter: Callable

## Optional shield the owner sets: func(from: Vector2, attack: StringName) ->
## bool, true if it stops an attack coming from there. Unlike `guard`, which
## lets attacks pass through, a blocked shot stops where it hit.
var blocker: Callable

var _invulnerable_left: float = 0.0


func _physics_process(delta: float) -> void:
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


## Ignores hits for `seconds` (e.g. right after a respawn).
func make_invulnerable(seconds: float) -> void:
	_invulnerable_left = maxf(_invulnerable_left, seconds)


## Attacks call this before receive_hit(). Returns true if a shield stopped
## the attack: it does no damage, and a projectile ends there.
func try_block(from: Vector2, attack: StringName = &"") -> bool:
	if not blocker.is_valid() or (health and health.is_dead()) or not blocker.call(from, attack):
		return false
	blocked.emit(from, attack)
	return true


## Returns true if the hit counted.
func receive_hit(damage: int, from: Vector2, attack: StringName = &"") -> bool:
	if _invulnerable_left > 0.0 or (health and health.is_dead()):
		return false
	if guard.is_valid() and guard.call():
		return false
	if damage_filter.is_valid():
		damage = damage_filter.call(damage, attack)
	_invulnerable_left = invulnerable_time
	hit.emit(damage, from, attack)
	if health:
		health.take_damage(damage)
	return true
