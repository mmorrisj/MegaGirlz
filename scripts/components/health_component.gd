class_name HealthComponent
extends Node
## Hit points for anything that can be hurt. Emits damaged on every hit and
## died once when health reaches zero.

signal damaged(amount: int, remaining: int)
signal died
signal restored
signal healed(amount: int, remaining: int)

@export var max_health: int = 3

var health: int = 0


func _ready() -> void:
	health = max_health


func is_dead() -> bool:
	return health <= 0


## Restores up to `amount`, never past max_health. A knocked-out owner
## can't be healed. Returns how much was actually restored.
func heal(amount: int) -> int:
	if is_dead():
		return 0
	var restored_amount: int = mini(amount, max_health - health)
	if restored_amount <= 0:
		return 0
	health += restored_amount
	healed.emit(restored_amount, health)
	return restored_amount


## Back to full health (e.g. on respawn).
func restore() -> void:
	health = max_health
	restored.emit()


func take_damage(amount: int) -> void:
	if is_dead():
		return
	health = maxi(health - amount, 0)
	damaged.emit(amount, health)
	if health == 0:
		died.emit()
