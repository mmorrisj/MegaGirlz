class_name StageDoor
extends Area2D
## The way out of a stage. When the active sister walks into it, it lights up
## and emits `entered`, once; the level decides what that means. Place its
## origin on the ground. Drawn in code (placeholder art).

signal entered

const SIZE := Vector2(32, 48)

@export var frame_color: Color = Color(0.36, 0.08, 0.62)
@export var trim_color: Color = Color(0.58, 0.27, 0.95)
## Above 1.0 so the light glows with HDR glow.
@export var light_color: Color = Color(1.0, 1.7, 2.2)

var is_used: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if is_used or not body is Sister:
		return
	is_used = true
	queue_redraw()
	entered.emit()


func _draw() -> void:
	var door := Rect2(-SIZE.x / 2.0, -SIZE.y, SIZE.x, SIZE.y)
	draw_rect(door.grow_individual(4, 6, 4, 0), Color.BLACK)
	draw_rect(door.grow_individual(3, 5, 3, 0), frame_color)
	draw_rect(Rect2(door.position + Vector2(-3, -5), Vector2(SIZE.x + 6, 1)), trim_color)
	draw_rect(Rect2(door.position + Vector2(-3, -5), Vector2(1, SIZE.y + 5)), trim_color)
	draw_rect(door, light_color if is_used else Color(0.05, 0.03, 0.1))
	if not is_used:
		# Two shutters with a lit seam, so it reads as a way through.
		for x: float in [-14.0, 2.0]:
			draw_rect(Rect2(x, -SIZE.y + 2.0, 12, SIZE.y - 2.0), Color(0.2, 0.1, 0.34))
			for y in range(6, int(SIZE.y) - 4, 8):
				draw_rect(Rect2(x + 2.0, -SIZE.y + y, 8, 1), frame_color)
		draw_rect(Rect2(-1, -SIZE.y + 2.0, 2, SIZE.y - 2.0), light_color)
	# Lamp over the door.
	draw_rect(Rect2(-6, -SIZE.y - 4.0, 12, 2), light_color)
