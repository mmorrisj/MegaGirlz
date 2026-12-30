class_name CaveIn
extends Area2D
## Sharp rocks at the bottom of a hole where the floor fell in. Touching them
## puts the sister back at `back_to`, for 1 health (see Avalanche). Origin at
## the left end of the hole's bottom.

signal fell_in(to: Vector2)

const LIT: Color = Color8(133, 212, 179)
const FACE: Color = Color8(78, 130, 125)
const DARK: Color = Color8(16, 32, 35)
## Width of one sharp rock.
const TOOTH: int = 13

@export var width: float = 208.0
@export var height: float = 20.0
## Where she stands again, in the level's coordinates.
@export var back_to: Vector2 = Vector2.ZERO

## Overlaps are a frame old, so she still seems to be here just after she was
## put back. One fall counts once.
var _caught_her: bool = false

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(width, height - 4.0)
	_shape.shape = box
	_shape.position = Vector2(width / 2.0, -box.size.y / 2.0)


func _physics_process(_delta: float) -> void:
	var is_here: bool = false
	for body in get_overlapping_bodies():
		var sister := body as Sister
		if sister and sister.input:
			is_here = true
	if is_here and not _caught_her:
		fell_in.emit(back_to)
	_caught_her = is_here


func _draw() -> void:
	draw_rect(Rect2(0, -4, width, 4), FACE)
	for i in int(width / TOOTH):
		var tall: int = int(height) - (i * 5) % 7
		for row in tall:
			# Wide at the bottom, 2 px at the tip, lit on the left.
			var wide: int = maxi(int(TOOTH * (tall - row) / tall), 2)
			var x: float = i * TOOTH + int((TOOTH - wide) / 2.0)
			draw_rect(Rect2(x - 1, -row - 1, wide + 2, 1), DARK)
			draw_rect(Rect2(x, -row - 1, wide, 1), FACE)
			draw_rect(Rect2(x, -row - 1, maxi(wide / 3, 1), 1), LIT)
