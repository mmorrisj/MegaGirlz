class_name AbilityLock
extends Hurtbox
## A spot that opens for one sister's move and nothing else, e.g. Gigi's dash.
## Any other hit only bounces off. Opens once, for good,
## unless someone calls lock().

signal opened
## Hit by the wrong attack.
signal refused

## The attack it opens for; see Hitbox.attack.
@export var opens_for: StringName = &""

var _open: bool = false


func _ready() -> void:
	hit.connect(_on_hit)


func is_open() -> bool:
	return _open


## Shut again, as at first.
func lock() -> void:
	_open = false
	set_deferred(&"monitorable", true)


func _on_hit(_damage: int, _from: Vector2, attack: StringName) -> void:
	if _open:
		return
	if attack != opens_for:
		refused.emit()
		return
	_open = true
	set_deferred(&"monitorable", false)
	opened.emit()
