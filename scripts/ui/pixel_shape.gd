class_name PixelShape
extends Node2D
## A small shape drawn from rows of text, "#" for a filled pixel, like the
## letters of PixelLabel. Centered on the node's position.

@export var rows: PackedStringArray = []:
	set(value):
		rows = value
		queue_redraw()
## Above 1.0 glows with HDR glow.
@export var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()
## Drawn one shape pixel wide around it, so it reads on any background.
## Fully transparent turns it off.
@export var outline_color: Color = Color.TRANSPARENT:
	set(value):
		outline_color = value
		queue_redraw()
## Screen pixels per shape pixel. Whole numbers only, so it stays crisp.
@export_range(1, 8) var pixel_scale: int = 1:
	set(value):
		pixel_scale = value
		queue_redraw()


func _draw() -> void:
	if rows.is_empty():
		return
	var origin := Vector2(-Vector2i(rows[0].length(), rows.size()) * pixel_scale / 2)
	if outline_color.a > 0.0:
		for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_draw_rows(origin + side * pixel_scale, outline_color)
	_draw_rows(origin, color)


func _draw_rows(origin: Vector2, ink: Color) -> void:
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				draw_rect(Rect2(origin + Vector2(x, y) * pixel_scale, Vector2(pixel_scale, pixel_scale)), ink)
