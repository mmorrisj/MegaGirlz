class_name ConveyorBelt
extends StaticBody2D
## A floor that runs. Whoever stands on it is carried along, and whoever jumps
## off it keeps its speed until she lands (see Sister). Its origin is the left
## end of its top edge.
##
## The arrows move with it: teal ahead (right), red back (left). Their shape
## shows the way too, so color is never the only sign.

const HEIGHT: int = 16
const TILE: Texture2D = preload("res://assets/props/cargo_hall/belt.png")
const ARROW: Texture2D = preload("res://assets/props/cargo_hall/arrow.png")
const ARROW_GAP: int = 48

@export var length: int = 384
## Pixels per second: right is positive, left is negative.
@export var speed: float = -70.0:
	set(value):
		speed = value
		_apply_speed()
## Above 1.0 so they glow.
@export var ahead_color: Color = Color(0.4, 1.7, 1.5)
@export var back_color: Color = Color(2.0, 0.45, 0.3)

var _offset: float = 0.0
var _drawn: int = 0
var _halted: bool = false


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(length, HEIGHT)
	var shape: CollisionShape2D = $CollisionShape2D
	shape.shape = box
	shape.position = box.size / 2.0
	var stoppable: Stoppable = $Stoppable
	stoppable.stopped.connect(_halt.bind(true))
	stoppable.resumed.connect(_halt.bind(false))
	_apply_speed()


## How fast it runs right now: 0 while something has stopped it.
func get_speed() -> float:
	return 0.0 if _halted else speed


## Speed of the belt that carries `body`, straight or on a crate. 0 on any
## other floor.
static func speed_under(body: CharacterBody2D) -> float:
	if is_zero_approx(body.get_platform_velocity().x):
		return 0.0
	# Only looks; it moves nothing.
	var floor_hit: KinematicCollision2D = body.move_and_collide(Vector2(0, 2), true)
	if floor_hit == null:
		return 0.0
	var belt := floor_hit.get_collider() as ConveyorBelt
	var crate := floor_hit.get_collider() as BeltCrate
	if crate:
		belt = crate.belt
	return belt.get_speed() if belt else 0.0


func _halt(halted: bool) -> void:
	_halted = halted
	_apply_speed()


func _apply_speed() -> void:
	# Godot carries whoever stands on a body by this, without moving it.
	constant_linear_velocity = Vector2(get_speed(), 0)


func _physics_process(delta: float) -> void:
	_offset = fposmod(_offset + get_speed() * delta, float(ARROW_GAP * TILE.get_width()))
	if int(_offset) != _drawn:
		_drawn = int(_offset)
		queue_redraw()


func _draw() -> void:
	# Whole pixels only, so it doesn't shimmer.
	var shift: int = posmod(_drawn, TILE.get_width())
	draw_texture_rect_region(TILE, Rect2(0, 0, length, HEIGHT), Rect2(-shift, 0, length, HEIGHT))
	var width: int = ARROW.get_width()
	var first: int = posmod(_drawn, ARROW_GAP)
	for x in range(first, length - width, ARROW_GAP):
		var ahead: bool = speed > 0.0
		var place := Rect2(x, 5, width if ahead else -width, ARROW.get_height())
		draw_texture_rect(ARROW, place, false, ahead_color if ahead else back_color)
