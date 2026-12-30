class_name HeartMachine
extends Node2D
## The great machine that holds the Heart, on the wall behind the last fight:
## a ring with cables running up from it, between pillars. Silent and dark
## until light_up(), when the Heart, the ring and the pillars' lamps come on.
## Drawn in code, in whole pixels. Its origin is the middle of the Heart.

@export var ring_radius: int = 78
@export var ring_width: int = 15
## The wall it stands in, measured from the origin.
@export var wall: Rect2 = Rect2(-240, -110, 496, 230)
@export var pillar_spacing: int = 88

@export_group("Colors")
@export var wall_color: Color = Color(0.068, 0.06, 0.145)
@export var pillar_color: Color = Color(0.11, 0.09, 0.22)
@export var edge_color: Color = Color(0.21, 0.18, 0.4)
@export var ring_color: Color = Color(0.1, 0.08, 0.2)
@export var hollow_color: Color = Color(0.025, 0.022, 0.05)
@export var cable_color: Color = Color(0.15, 0.12, 0.29)
## The Heart, silent.
@export var dark_heart: Color = Color(0.24, 0.16, 0.33)
## Above 1.0 so they glow with HDR glow.
@export var lit_heart: Color = Color(1.7, 0.3, 0.55)
@export var lamp_color: Color = Color(0.5, 1.5, 1.7)

## 0 is dark, 1 fully lit.
var light: float = 0.0:
	set(value):
		light = value
		queue_redraw()
		if is_node_ready():
			for piece in _heart.get_pieces():
				piece.color = dark_heart.lerp(lit_heart, light)

@onready var _heart: HeartPieces = $Heart


func _ready() -> void:
	light = 0.0


## Lights everything over `seconds`. Await the returned tween's `finished`.
func light_up(seconds: float) -> Tween:
	var rise: Tween = create_tween()
	rise.tween_property(self, "light", 1.0, seconds).set_trans(Tween.TRANS_SINE)
	return rise


func _draw() -> void:
	draw_rect(wall, wall_color)
	for side: int in [-1, 1]:
		for i in 3:
			var x: float = side * (pillar_spacing * (i + 0.5))
			draw_rect(Rect2(x - 5, wall.position.y, 10, wall.size.y), pillar_color)
			draw_rect(Rect2(x - 5, wall.position.y, 2, wall.size.y), edge_color)
			var lamp: Color = edge_color.lerp(lamp_color, light)
			if i == 0:
				continue  # Behind the ring.
			for y: int in [-60, 0, 60]:
				draw_rect(Rect2(x, y - 5, 2, 10), lamp)
	_draw_disc(ring_radius, edge_color.lerp(lit_heart, light * 0.7))
	_draw_disc(ring_radius - 2, ring_color)
	_draw_disc(ring_radius - ring_width, edge_color.lerp(lit_heart, light * 0.4))
	_draw_disc(ring_radius - ring_width - 1, hollow_color)
	for side: int in [-1, 1]:
		_draw_cable(Vector2(side * 50, 0), Vector2(side * 100, wall.position.y))
		_draw_cable(Vector2(side * 70, 0), Vector2(side * 140, wall.position.y))


## A filled circle of whole-pixel rows, so its edge is as crisp as a sprite's.
func _draw_disc(radius: int, color: Color) -> void:
	for y in range(-radius, radius):
		var half: float = roundf(sqrt(radius * radius - (y + 0.5) * (y + 0.5)))
		draw_rect(Rect2(-half, y, half * 2.0, 1.0), color)


func _draw_cable(from: Vector2, to: Vector2) -> void:
	for y in range(int(to.y), int(from.y)):
		var x: float = roundf(remap(y, from.y, to.y, from.x, to.x))
		draw_rect(Rect2(x - 3, y, 6, 1), cable_color)
