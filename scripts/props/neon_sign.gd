class_name NeonSign
extends StaticBody2D
## A shop sign to stand on that switches on and off. Lit it holds her, and
## can be jumped up through; dark she falls through. It flickers just before
## it goes dark. Its origin is the middle of its top edge.
##
## Place flickering signs only over something safe to land on, never over a pit.
## With `waits_for_switch` on it stays dark until switch_on(), then lit for good.

## Emitted as it starts to flicker, if it is on screen (its buzz plays then).
signal warned

## A flash is one dim and one bright spell. More than 3 a second can be
## harmful to look at, so don't shorten this.
const FLICKER_STEP: float = 1.0 / 6.0

@export var size: Vector2 = Vector2(56, 14)
@export var text: String = "OPEN"
## Kept dimmer than the sisters and their attacks.
@export var color: Color = Color(0.2, 1.25, 1.3)
@export var waits_for_switch: bool = false
@export_group("Timing")
@export var lit_time: float = 2.0
@export var dark_time: float = 1.2
## The last part of the lit time, as a warning. She can still stand on it.
@export var flicker_time: float = 0.5
## Seconds before it first lights up, to set signs off one after another.
@export var start_delay: float = 0.0

var _time: float = 0.0
var _lit: bool = false
var _bright: bool = false
var _warning: bool = false
var _switched_on: bool = false

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _label: PixelLabel = $Label


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(size.x, 6)
	_shape.shape = box
	_shape.position = Vector2(0, 3)
	_label.position = Vector2(0, ceilf(size.y / 2.0) + 1.0)
	_label.text = text
	_time = -start_delay
	_update()
	_show()


func is_lit() -> bool:
	return _lit


## Lights a sign that waits for a switch.
func switch_on() -> void:
	_switched_on = true
	_update()


## Seconds until it goes dark, or 0 if it is.
func get_lit_time_left() -> float:
	if waits_for_switch:
		return INF if _lit else 0.0
	return lit_time - _get_phase() if _lit else 0.0


## Whether it looks lit right now: false while dark and in the dim spells of
## its flicker.
func is_bright() -> bool:
	return _bright


func _physics_process(delta: float) -> void:
	_time += delta
	_update()


func _get_phase() -> float:
	return fposmod(_time, lit_time + dark_time)


func _update() -> void:
	if waits_for_switch:
		_lit = _switched_on
		# It may be lit by a star, in the middle of a physics step.
		_shape.set_deferred(&"disabled", not _lit)
		if _bright != _lit:
			_bright = _lit
			_show()
		return
	var phase: float = _get_phase()
	_lit = phase < lit_time
	_shape.disabled = not _lit
	var flicker: float = phase - (lit_time - flicker_time)
	var bright: bool = _lit and (flicker < 0.0 or int(flicker / FLICKER_STEP) % 2 == 1)
	if bright != _bright:
		_bright = bright
		_show()
	var warning: bool = _lit and flicker >= 0.0
	if warning and not _warning and _is_on_screen():
		warned.emit()
	_warning = warning


func _is_on_screen() -> bool:
	return get_viewport_rect().has_point(get_global_transform_with_canvas().origin)


func _show() -> void:
	_label.color = color if _bright else color * Color(0.25, 0.25, 0.25)
	queue_redraw()


func _draw() -> void:
	var box := Rect2(-size.x / 2.0, 0, size.x, size.y)
	if _bright:
		# A solid bright frame with a thick top edge to stand on.
		draw_rect(box, color)
		draw_rect(box.grow_individual(-1, -2, -1, -1), Color(0.02, 0.05, 0.1))
	else:
		# Only its corners show, so it doesn't look like something solid.
		draw_rect(box.grow(-1), Color(0.02, 0.05, 0.1, 0.6))
		var dim: Color = color * Color(0.35, 0.35, 0.35)
		dim.a = 1.0
		for x: float in [box.position.x, box.end.x - 5.0]:
			for y: float in [0.0, size.y - 1.0]:
				draw_rect(Rect2(x, y, 5, 1), dim)
