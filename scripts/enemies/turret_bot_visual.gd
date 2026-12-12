class_name TurretBotVisual
extends Node2D
## Placeholder art for the turret bot, drawn in code until real sprites exist:
## a squat dome on treads with a barrel and one eye that brightens while it
## charges a shot. Faces right; the turret flips it with scale.x. Its origin
## is the body's center, 6 px above the ground.

@export var body_color: Color = Color(0.5, 0.44, 0.38)
@export var shade_color: Color = Color(0.3, 0.26, 0.23)
@export var outline_color: Color = Color(0.09, 0.09, 0.11)
## Above 1.0 so the eye glows with HDR glow.
@export var eye_color: Color = Color(2.4, 0.7, 0.4)
## How much brighter the eye gets at the end of a charge.
@export var charge_brightness: float = 1.6

## 0 when idle, rising to 1 as a shot charges.
var charge: float = 0.0:
	set(value):
		if not is_equal_approx(value, charge):
			charge = value
			queue_redraw()


func _draw() -> void:
	# Treads.
	_rect(-7, 2, 14, 4, outline_color)
	_rect(-6, 3, 12, 2, shade_color)
	# Barrel, behind the dome's front edge.
	_rect(4, -5, 7, 4, outline_color)
	_rect(5, -4, 6, 2, shade_color)
	# Dome.
	_rect(-5, -8, 10, 1, outline_color)
	_rect(-6, -7, 12, 9, outline_color)
	_rect(-4, -7, 8, 1, body_color)
	_rect(-5, -6, 10, 7, body_color)
	_rect(-5, 0, 10, 1, shade_color)
	# Eye.
	var eye: Color = eye_color * (1.0 + charge * charge_brightness)
	eye.a = 1.0
	_rect(0, -5, 3, 2, outline_color)
	_rect(0, -5, 2, 2, eye)


func _rect(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)
