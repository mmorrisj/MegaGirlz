class_name CargoPress
extends Node2D
## The press at the end of a belt. It comes down slowly and steadily, always in
## sight, and whoever the belt brings under it is caught. Its origin is the
## left end of the belt's top; it fills the space up to `size`.

## The active sister is under it.
signal caught
## It hits the belt while she is in its room.
signal struck

const PICTURE: Texture2D = preload("res://assets/props/cargo_hall/press.png")

@export var size: Vector2 = Vector2(80, 64)
## Seconds for one stroke, down and up.
@export var stroke_time: float = 2.4
## Its lit edge, above 1.0 so it glows.
@export var glow_color: Color = Color(2.2, 0.35, 0.25)

## Set by the CargoRoom.
var party: Party = null

var _time: float = 0.0
var _drawn: int = -1


## Checked by place, not by an Area2D, which would notice her a step late.
func has(sister: Sister) -> bool:
	var at: Vector2 = sister.global_position - global_position
	return at.x < size.x and at.x > -16.0 and at.y < 0.0 and at.y > -size.y


## Stops for good, and catches nobody any more.
func stand_still() -> void:
	set_physics_process(false)


func _is_heard() -> bool:
	return party.get_active().global_position.x > global_position.x and party.get_active().global_position.x < global_position.x + 480.0


func _physics_process(delta: float) -> void:
	var strokes: int = int(_time / stroke_time + 0.5)
	_time += delta
	if int(_time / stroke_time + 0.5) > strokes and _is_heard():
		struck.emit()
	var depth: int = int((0.5 - 0.5 * cos(_time * TAU / stroke_time)) * (size.y - PICTURE.get_height()))
	if depth != _drawn:
		_drawn = depth
		queue_redraw()
	if not party.is_down(party.get_active()) and has(party.get_active()):
		caught.emit()


func _draw() -> void:
	draw_rect(Rect2(0, -size.y, size.x, size.y), Color(0.05, 0.02, 0.08))
	var top: float = -size.y + maxi(_drawn, 0)
	# The rods it hangs from.
	for x: float in [16.0, size.x - 24.0]:
		draw_rect(Rect2(x, -size.y, 8, top + size.y), Color(0.38, 0.06, 0.64))
	draw_texture_rect(PICTURE, Rect2(0, top, size.x, PICTURE.get_height()), true)
	draw_rect(Rect2(0, top + PICTURE.get_height() - 2, size.x, 2), glow_color)
