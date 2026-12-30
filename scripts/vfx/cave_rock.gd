class_name CaveRock
extends RefCounted
## Fills a box with the cave's speckled rock, lighter than the walls so it
## reads as a thing of its own, with a dark rim.

const TEXTURE: Texture2D = preload("res://assets/tiles/magic_cliffs/cave.png")
## The speckled rock in that picture.
const FROM: Rect2 = Rect2(4, 16, 32, 48)
const TINT: Color = Color(1.9, 1.75, 1.5)
const RIM: Color = Color(0.04, 0.08, 0.09)


static func draw(on: CanvasItem, box: Rect2) -> void:
	on.draw_rect(box.grow(1.0), RIM)
	for y in range(0, int(box.size.y), int(FROM.size.y)):
		for x in range(0, int(box.size.x), int(FROM.size.x)):
			var part: Vector2 = (box.size - Vector2(x, y)).min(FROM.size)
			on.draw_texture_rect_region(TEXTURE, Rect2(box.position + Vector2(x, y), part), Rect2(FROM.position, part), TINT)
