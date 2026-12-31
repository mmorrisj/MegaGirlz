class_name CrateChute
extends Node2D
## Puts crates on a belt, in a rhythm that never changes, and takes them off
## where the press gets them. Its origin is where they start, behind the flap,
## at the belt's top.

const CRATE_SCENE: PackedScene = preload("res://scenes/props/belt_crate.tscn")

@export var belt: ConveyorBelt
## Room between a crate and the one before, over and over, in pixels.
@export var gaps: PackedFloat32Array = [150.0, 130.0, 190.0]
## How far they ride.
@export var ride: float = 372.0
## At the start of a try they fill the belt up to this far from the chute, so
## none waits where she lands.
@export var filled: float = 200.0
## Holds the next crate back while she is this close, so none comes out into her.
@export var hold_off: float = 84.0

## Set by the CargoRoom.
var party: Party = null

var _next: int = 0
## How far the belt has run since the last crate.
var _run: float = 0.0


## Clears the belt and lays out the first crates, the same every time. The
## CargoRoom calls it before the first try too.
func reset() -> void:
	for crate in get_crates():
		remove_child(crate)
		crate.queue_free()
	_next = 0
	_run = 0.0
	var x: float = filled
	while x > 0.0:
		_add_crate(x)
		x -= _take_gap()
	# The one before the mouth has come this far already.
	_run = _gap_before() + x


func get_crates() -> Array[BeltCrate]:
	var crates: Array[BeltCrate] = []
	crates.assign(get_children().filter(func(child: Node) -> bool: return child is BeltCrate))
	return crates


func _physics_process(delta: float) -> void:
	for crate in get_crates():
		if absf(crate.position.x) > ride:
			crate.queue_free()
	_run += absf(belt.get_speed()) * delta
	if _run >= gaps[_next] and not _is_she_close():
		_run = 0.0
		_take_gap()
		_add_crate(0.0)


func _is_she_close() -> bool:
	return absf(party.get_active().global_position.x - global_position.x) < hold_off


func _take_gap() -> float:
	var gap: float = gaps[_next]
	_next = (_next + 1) % gaps.size()
	return gap


func _gap_before() -> float:
	return gaps[posmod(_next - 1, gaps.size())]


func _add_crate(ridden: float) -> void:
	var crate: BeltCrate = CRATE_SCENE.instantiate()
	crate.belt = belt
	crate.position = Vector2(ridden * signf(belt.speed), 0)
	add_child(crate)
