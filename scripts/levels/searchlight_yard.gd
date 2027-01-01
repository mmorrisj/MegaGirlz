class_name SearchlightYard
extends Node2D
## A yard to cross without being seen: Searchlights to stay out of, and
## LiftingCovers to hide behind, all children of this node. Seen for
## `grace_time`, she is back at the yard's start, unhurt. Its origin is the
## yard's left end, on the ground.
##
## The first stretch is always dark. Standing there puts every cover back.

## The alarm: she has been seen.
signal seen
## The last yard only: a lamp goes out, and then all of them are.
signal lamp_out
signal finished

@export var party: Party
@export var width: float = 480.0
## The dark stretch at the start, and where she is put back.
@export var start_width: float = 48.0
@export var start_x: float = 40.0
## Seconds in the light before she counts as seen.
@export var grace_time: float = 0.25
@export_group("Last yard")
## Past this the lamps go out one after the other. 0: they never do.
@export var finish_x: float = 0.0
## Shut until they are out.
@export var gate: ArenaGate
@export var lamp_out_gap: float = 0.3

var _lit_time: float = 0.0
var _caught: bool = false
var _finished: bool = false
var _lamps: Array[Searchlight] = []
var _covers: Array[LiftingCover] = []


func _ready() -> void:
	# After the sisters and the lamps have moved.
	process_physics_priority = 5
	for child in get_children():
		if child is Searchlight:
			_lamps.append(child)
		elif child is LiftingCover:
			_covers.append(child)
	if gate:
		# The gate opens itself as it gets ready, which may be after this.
		gate.close.call_deferred()


func get_lamps() -> Array[Searchlight]:
	return _lamps


func get_covers() -> Array[LiftingCover]:
	return _covers


func is_finished() -> bool:
	return _finished


## Her body right now: lower in Evie's slide.
static func get_box(sister: Sister) -> Rect2:
	var collision: CollisionShape2D = sister.get_collision_shape()
	return collision.global_transform * collision.shape.get_rect()


func is_hidden(sister: Sister) -> bool:
	return _covers.any(func(cover: LiftingCover) -> bool: return cover.hides(sister.global_position))


func _physics_process(delta: float) -> void:
	var sister: Sister = party.get_active()
	var x: float = sister.global_position.x - global_position.x
	if _caught:
		_send_back(sister)
		return
	for cover in _covers:
		cover.set_hiding(cover.hides(sister.global_position))
	if x < 0.0 or x >= width or _finished or party.is_down(sister):
		_look_away()
		return
	if x < start_width:
		for cover in _covers:
			cover.restore()
	if finish_x > 0.0 and x > finish_x and sister.is_on_floor():
		_finish()
		return
	_look_for(sister, delta)


func _look_away() -> void:
	_lit_time = 0.0
	for lamp in _lamps:
		lamp.suspicion = 0.0


func _look_for(sister: Sister, delta: float) -> void:
	var box: Rect2 = get_box(sister)
	var hidden: bool = is_hidden(sister)
	var seeing: Array[Searchlight] = []
	for lamp in _lamps:
		if not hidden and lamp.sees(box):
			seeing.append(lamp)
	_lit_time = _lit_time + delta if not seeing.is_empty() else 0.0
	for lamp in _lamps:
		lamp.suspicion = clampf(_lit_time / grace_time, 0.0, 1.0) if lamp in seeing else 0.0
	if _lit_time >= grace_time:
		_caught = true
		seen.emit()
		# A held breath, so the player sees which light it was. The next step,
		# the one that sends her back, comes after it.
		HitStop.freeze(get_tree(), 0.3)


func _send_back(sister: Sister) -> void:
	_caught = false
	_look_away()
	sister.arrive_at(global_position + Vector2(start_x, -21), 0.0)


func _finish() -> void:
	_finished = true
	_look_away()
	for lamp in _lamps:
		await get_tree().create_timer(lamp_out_gap, false).timeout
		lamp.go_out()
		lamp_out.emit()
	if gate:
		gate.open()
	finished.emit()
