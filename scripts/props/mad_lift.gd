class_name MadLift
extends AnimatableBody2D
## A lift gone mad: it shoots up and down and shakes off whoever tries to get
## on. Stopped by Hush's silence it holds still, and if a sister stands on it
## when it wakes, it remembers its work: it carries her up and waits until she
## has left. Its origin is the middle of its top edge, at the bottom.

enum State { MAD, CARRYING, WAITING }

const THICKNESS: float = 8.0

@export var width: float = 48.0
## How far up it goes.
@export var climb: float = 136.0
## Seconds up and down again while it is mad.
@export var period: float = 1.3
## Pixels per second while it carries her.
@export var carry_speed: float = 130.0
## Seconds it stays up after she has left.
@export var wait_time: float = 0.5
@export var plate_color: Color = Color(0.22, 0.28, 0.28)
@export var edge_color: Color = Color(0.48, 0.63, 0.6)
@export var rail_color: Color = Color(0.1, 0.13, 0.13)
## Its lamps, above 1.0 so they glow: mad, and working as it should.
@export var mad_color: Color = Color(2.2, 0.6, 0.25)
@export var calm_color: Color = Color(0.6, 1.8, 1.2)

var state: State = State.MAD
## Set by the level.
var party: Party = null

var _time: float = 0.0
var _start: Vector2 = Vector2.ZERO
var _up: float = 0.0

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(width, THICKNESS)
	_shape.shape = box
	_shape.position = Vector2(0, THICKNESS / 2.0)
	_shape.disabled = true
	_start = position
	var stoppable: Stoppable = $Stoppable
	stoppable.stopped.connect(_on_stopped)
	stoppable.resumed.connect(_on_resumed)


## Can she stand on it right now?
func holds() -> bool:
	return not _shape.disabled


func _on_stopped() -> void:
	_shape.set_deferred(&"disabled", false)


func _on_resumed() -> void:
	if state == State.MAD:
		if _has_rider():
			state = State.CARRYING
		else:
			_shape.set_deferred(&"disabled", true)


## True if the active sister stands on it.
func _has_rider() -> bool:
	if party == null:
		return false
	var sister: Sister = party.get_active()
	var feet: Vector2 = sister.global_position + Vector2(0, 20) - global_position
	return sister.is_on_floor() and absf(feet.x) < width / 2.0 + 6.0 and absf(feet.y) < 6.0


func _physics_process(delta: float) -> void:
	match state:
		State.MAD:
			_time += delta
			_up = climb * (0.5 - 0.5 * cos(_time * TAU / period))
		State.CARRYING:
			_up = minf(_up + carry_speed * delta, climb)
			if _up >= climb:
				state = State.WAITING
				_time = 0.0
		State.WAITING:
			_time = 0.0 if _has_rider() else _time + delta
			if _time > wait_time:
				# Mad again, from the top of its way.
				state = State.MAD
				_time = period / 2.0
				_shape.set_deferred(&"disabled", true)
	# Whole pixels only, so it doesn't shimmer.
	position = (_start + Vector2(0, -_up)).round()
	queue_redraw()


func _draw() -> void:
	var left: float = -width / 2.0
	# The rails stay where they are while it moves.
	for x: float in [left + 4.0, width / 2.0 - 8.0]:
		draw_rect(Rect2(x, _up - climb - 8.0, 4, climb + THICKNESS + 8.0), rail_color)
	draw_rect(Rect2(left, 0, width, THICKNESS), plate_color)
	draw_rect(Rect2(left, 0, width, 1), edge_color)
	var lamp: Color = mad_color if state == State.MAD else calm_color
	for x: float in [left + 2.0, width / 2.0 - 8.0]:
		draw_rect(Rect2(x, 3, 6, 3), lamp)
