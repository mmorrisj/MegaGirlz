@tool
class_name SteelBlock
extends StaticBody2D
## A solid piece of the cargo hall, in any size: a ledge or a wall. Its origin
## is its top left corner.

const TOP: Texture2D = preload("res://assets/props/cargo_hall/steel_top.png")
const FILL: Texture2D = preload("res://assets/props/cargo_hall/steel_fill.png")

@export var size: Vector2 = Vector2(96, 16):
	set(value):
		size = value
		queue_redraw()


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = size
	var shape: CollisionShape2D = $CollisionShape2D
	shape.shape = box
	shape.position = size / 2.0


func _draw() -> void:
	draw_texture_rect(FILL, Rect2(Vector2.ZERO, size), true)
	draw_texture_rect(TOP, Rect2(0, 0, size.x, TOP.get_height()), true)
