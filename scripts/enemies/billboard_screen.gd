class_name BillboardScreen
extends Node2D
## One of the neon billboard's hanging screens. Dark, it is scenery; lit, it
## shows the boss's face and can be hit. The boss moves and lights it.
## Its origin is its middle.

## How far up its cables reach.
@export var cable_length: float = 240.0

## 0 normally, rising to 1 through a warning: the face brightens.
var charge: float = 0.0:
	set(value):
		charge = value
		_update_color()

var _lit: bool = false
var _color: Color = Color.WHITE

@onready var _panel: Sprite2D = $Panel
@onready var _face: AnimatedSprite2D = $Face
@onready var _hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	go_dark()


func get_hurtbox() -> Hurtbox:
	return _hurtbox


func is_lit() -> bool:
	return _lit


## The bottom edge, where the beam and the bolt leave it.
func get_muzzle() -> Vector2:
	return position + Vector2(0, _panel.texture.get_height() / 2.0)


## idle, aim, fire, wave or glitch. The color shows its mood.
func show_face(animation: StringName, color: Color) -> void:
	_lit = true
	_color = color
	charge = 0.0
	_face.show()
	_face.play(animation)


func go_dark() -> void:
	_lit = false
	charge = 0.0
	_face.hide()


## White-hot for a moment, when it is hit.
func flash() -> void:
	_panel.self_modulate = Color(3.0, 3.0, 3.0)
	# Real time, so the flash ends on time even during hit-stop.
	await get_tree().create_timer(0.08, true, false, true).timeout
	_panel.self_modulate = Color.WHITE


func _update_color() -> void:
	if is_node_ready():
		_face.self_modulate = Color(_color * (1.0 + charge * 0.8), 1.0)


func _draw() -> void:
	for x: float in [-29.0, 27.0]:
		draw_rect(Rect2(x, -cable_length, 2, cable_length - 26.0), Color(0.13, 0.17, 0.23))
