class_name Boulders
extends RefCounted
## Draws the avalanche's loose rock from boulders.png (made by
## tools/backgrounds/build_cave.py): four sizes, 0 the biggest.

const TEXTURE: Texture2D = preload("res://assets/tiles/magic_cliffs/boulders.png")
const CELL: float = 32.0
const SIZES: int = 4
## Between the stones of a heap.
const DARK: Color = Color8(25, 49, 51)


static func draw(on: CanvasItem, middle: Vector2, size: int) -> void:
	on.draw_texture_rect_region(TEXTURE, Rect2((middle - Vector2(CELL, CELL) / 2.0).round(), Vector2(CELL, CELL)), Rect2(size * CELL, 0, CELL, CELL))
