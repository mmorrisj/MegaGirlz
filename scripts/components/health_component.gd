class_name HealthComponent
extends Node
## Hit points for anything that can be hurt. Emits damaged on every hit and
## died once when health reaches zero.

signal damaged(amount: int, remaining: int)
signal died
signal restored

@export var max_health: int = 3

var health: int = 0


func _ready() -> void:
	health = max_health


func is_dead() -> bool:
	return health <= 0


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
