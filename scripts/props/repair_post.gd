class_name RepairPost
extends Checkpoint
## A checkpoint that also puts the whole team back on their feet at full
## health, every time one of them touches it. For stages that need a certain
## sister: a knocked-out one is never far from help. See Party.

## Someone was hurt and now isn't.
signal repaired

## A green cross on its lamp, above 1.0 so it glows.
@export var cross_color: Color = Color(0.5, 2.0, 0.9)


func _draw() -> void:
	super()
	draw_rect(Rect2(-6, -41, 12, 12), Color(0.07, 0.05, 0.12))
	draw_rect(Rect2(-1, -39, 2, 8), cross_color)
	draw_rect(Rect2(-4, -36, 8, 2), cross_color)
