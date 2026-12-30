class_name GadgetKind
extends Resource
## What a gadget is: its name, how often it can be used, how it looks as an
## icon, and the scene that does the work. One .tres per gadget; pickups and
## the health display read it too.

@export var display_name: String = ""
@export var max_uses: int = 5
## A scene whose root is a Gadget.
@export var scene: PackedScene
## Rows of pixels for the pickup: X light, o dark, * glowing, . empty.
@export var icon: PackedStringArray = []
## The same for the health display, where a row is only 5 pixels tall.
@export var small_icon: PackedStringArray = []


## Draws `rows` on `canvas` with its top-left corner at `at`.
static func draw_icon(canvas: CanvasItem, rows: PackedStringArray, at: Vector2, steel: Color, glow: Color) -> void:
	for y in rows.size():
		for x in rows[y].length():
			var pixel: String = rows[y][x]
			if pixel == ".":
				continue
			var color: Color = steel
			if pixel == "o":
				color = steel.darkened(0.5)
			elif pixel == "*":
				color = glow
			canvas.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), color)
