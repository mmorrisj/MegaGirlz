class_name GadgetSlot
extends Node
## Holds the one gadget a sister can carry. She keeps it while her sisters
## are on stage, and loses it when it is used up or she is knocked out.

@export var body: Sister
@export var health: HealthComponent

var _gadget: Gadget = null


func _ready() -> void:
	health.died.connect(lose)


## The gadget she carries, or null.
func get_gadget() -> Gadget:
	return _gadget


## Gives her a gadget: the same kind refills, another kind replaces hers.
## Returns false if she has no use for it (a full one already).
func take(kind: GadgetKind) -> bool:
	if health.is_dead():
		return false
	if _gadget and _gadget.kind == kind:
		if _gadget.is_full():
			return false
		_gadget.refill()
		return true
	_remove()
	_gadget = kind.scene.instantiate()
	_gadget.kind = kind
	body.add_ability(_gadget)
	return true


## Breaks off whatever she carries.
func lose() -> void:
	if _gadget:
		_gadget.pop()
		_remove()


## Breaks it off if it has no uses left (she may just have refilled it).
func lose_spent() -> void:
	if _gadget and _gadget.uses_left == 0:
		lose()


func _remove() -> void:
	if _gadget:
		body.remove_ability(_gadget)
		_gadget = null
