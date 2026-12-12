class_name GuardianBotVisual
extends Node2D
## Placeholder art for the Magic Cliffs boss, drawn in code until real
## sprites exist: a hulking robot with a wide visor and an arm cannon. Faces
## right; the boss flips it with scale.x. Its origin is the body's center,
## 16 px above the ground.

@export var body_color: Color = Color(0.36, 0.42, 0.5)
@export var shade_color: Color = Color(0.2, 0.23, 0.3)
@export var outline_color: Color = Color(0.07, 0.07, 0.1)
## Shoulder stripes once it gets angry.
@export var angry_color: Color = Color(0.75, 0.2, 0.18)
## Above 1.0 so the visor glows with HDR glow.
@export var eye_color: Color = Color(2.6, 0.9, 0.35)
@export var charge_brightness: float = 1.8

## 0 when idle, rising to 1 as a volley charges.
var charge: float = 0.0:
	set(value):
		if not is_equal_approx(value, charge):
			charge = value
			queue_redraw()

var angry: bool = false:
	set(value):
		if value != angry:
			angry = value
			queue_redraw()


func _draw() -> void:
	# Legs.
	_box(-11, 7, 8, 9, shade_color)
	_box(3, 7, 8, 9, shade_color)
	# Torso.
	_box(-14, -10, 28, 19, body_color)
	_rect(-12, 5, 24, 2, shade_color)
	# Shoulder stripes.
	var stripe: Color = angry_color if angry else shade_color
	_rect(-12, -8, 5, 2, stripe)
	_rect(7, -8, 5, 2, stripe)
	# Head and visor.
	_box(-8, -18, 16, 9, body_color)
	var eye: Color = eye_color * (1.0 + charge * charge_brightness)
	eye.a = 1.0
	_rect(-4, -15, 11, 3, outline_color)
	_rect(-3, -14, 9, 1, eye)
	# Chest core, same glow as the visor.
	_rect(-3, -4, 4, 4, outline_color)
	_rect(-2, -3, 2, 2, eye)
	# Arm cannon.
	_box(10, 2, 10, 7, shade_color)
	_rect(19, 4, 1, 3, eye)


## Filled rectangle with a 1 px outline around it.
func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	_rect(x - 1, y - 1, w + 2, h + 2, outline_color)
	_rect(x, y, w, h, color)


func _rect(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)
