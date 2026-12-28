class_name LevelBar
extends Node2D
## A row of blocks showing a level, such as a volume: filled up to `level`,
## dim after it. Drawn from the node's position to the right, centered on it
## vertically like PixelLabel.

const BLOCK: Vector2 = Vector2(6, 12)
const STEP: float = 9.0
const EMPTY_COLOR: Color = Color(0.3, 0.32, 0.4, 0.6)

@export var max_level: int = 10
@export var level: int = 10:
	set(value):
		level = value
		queue_redraw()
@export var color: Color = Color.WHITE:
	set(value):
		if value != color:
			color = value
			queue_redraw()


func _draw() -> void:
	for i in max_level:
		draw_rect(Rect2(Vector2(i * STEP, -BLOCK.y / 2.0), BLOCK), color if i < level else EMPTY_COLOR)
