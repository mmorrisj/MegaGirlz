class_name Hammer
extends Area2D
## A hammer that never rests: it beats so fast that nobody gets under it in
## time. Hush's silence lets its weight pull it up, out of the way, until it
## wakes. Its origin is the middle of the floor below it.

## The active sister is under it while it beats.
signal caught
## It hits the floor while she is near.
signal struck

@export var width: float = 28.0
## How high it goes, from the floor.
@export var lift: float = 56.0
## Seconds for one stroke, down and up.
@export var stroke_time: float = 0.5
## Where in its stroke it starts, from 0 (up) to 1. Two side by side half a
## stroke apart are never both up.
@export_range(0.0, 1.0) var start_at: float = 0.0
## Seconds it takes to rise once it is stopped.
@export var rise_time: float = 0.12
## She hears it from this far.
@export var heard_from: float = 200.0
@export var steel_color: Color = Color(0.22, 0.28, 0.28)
@export var light_color: Color = Color(0.48, 0.63, 0.6)
@export var dark_color: Color = Color(0.1, 0.13, 0.13)
## Its lower edge, above 1.0 so it glows.
@export var glow_color: Color = Color(2.2, 0.6, 0.25)

const HEAD: float = 26.0

## Set by the level.
var party: Party = null

var _time: float = 0.0
## Height of its lower edge above the floor.
var _height: float = 0.0:
	set(value):
		_height = value
		queue_redraw()


func _ready() -> void:
	# Only so that silence can tell how near it is.
	var box := RectangleShape2D.new()
	box.size = Vector2(width, lift)
	var shape: CollisionShape2D = $CollisionShape2D
	shape.shape = box
	shape.position = Vector2(0, -lift / 2.0)
	_time = start_at * stroke_time
	_height = lift
	($Stoppable as Stoppable).stopped.connect(_rise)


func get_height() -> float:
	return _height


## The tree's own tween: this node stands still while it is stopped.
func _rise() -> void:
	_time = 0.0
	get_tree().create_tween().bind_node($Stoppable).tween_property(self, "_height", lift, rise_time)


func _physics_process(delta: float) -> void:
	var beats: int = int(_time / stroke_time + 0.5)
	_time += delta
	_height = roundf(lift * (0.5 + 0.5 * cos(_time * TAU / stroke_time)))
	if party == null:
		return
	var sister: Sister = party.get_active()
	var at: Vector2 = sister.global_position - global_position
	if int(_time / stroke_time + 0.5) > beats and absf(at.x) < heard_from:
		struck.emit()
	# By place, not by overlap, which would notice her a step late. Her middle
	# is 21 px up, and she is a little over 40 px tall.
	if not party.is_down(sister) and absf(at.x) < width / 2.0 + 4.0 and at.y < 0.0 \
			and at.y > -lift - 40.0 and -at.y + 18.0 > _height:
		caught.emit()


func _draw() -> void:
	var left: float = -width / 2.0
	draw_rect(Rect2(-6, -lift - HEAD - 24.0, 12, lift + 24.0 - _height), dark_color)
	draw_rect(Rect2(left + 1, -_height - HEAD, width - 2, HEAD), steel_color)
	draw_rect(Rect2(left + 1, -_height - HEAD, width - 2, 2), light_color)
	for x: float in [left + 5.0, width / 2.0 - 8.0]:
		draw_rect(Rect2(x, -_height - HEAD + 7.0, 3, 10), dark_color)
	draw_rect(Rect2(left + 1, -_height - 3, width - 2, 3), glow_color)
