class_name CannonShot
extends Projectile
## The cannon arm's shot: a glowing ball with a short trail, drawn in code.

## Half-widths of the ball's rows, from its middle outward.
const ROWS: Array[int] = [7, 7, 6, 5, 3]
const CORE_ROWS: Array[int] = [4, 4, 3]

## Above 1.0 so it glows with HDR glow.
@export var brightness: float = 1.8

var color: Color = Color.WHITE


func _ready() -> void:
	super()
	($Light as PointLight2D).color = color


func _draw() -> void:
	var glow := Color(color.r * brightness, color.g * brightness, color.b * brightness)
	for i in 3:
		var size: float = 7.0 - i * 2.0
		draw_rect(Rect2(-direction.x * (12.0 + i * 7.0) - size / 2.0, -size / 2.0, size, size), Color(glow, 0.6 - i * 0.18))
	_draw_ball(ROWS, glow)
	_draw_ball(CORE_ROWS, Color(2.2, 2.2, 2.2))


func _draw_ball(rows: Array[int], ink: Color) -> void:
	for y in rows.size():
		draw_rect(Rect2(-rows[y], y, rows[y] * 2, 1), ink)
		draw_rect(Rect2(-rows[y], -y - 1, rows[y] * 2, 1), ink)
