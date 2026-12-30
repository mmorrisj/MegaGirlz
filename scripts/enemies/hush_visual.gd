class_name HushVisual
extends Node2D
## Hush's look, from her sprite sheets (assets/enemies/hush, built from
## hush.aseprite). Faces right; she flips it with scale.x. Its origin is her
## center, 20 px above the ground, like a sister's.
##
## A beam, an outline and her eye line take the color of the style she is
## fighting in. The mask is a sprite of its own: it cracks at half health, and
## falls off when she is beaten.

## Emitted when the mask has hit the floor.
signal mask_landed

const OUTLINE_SHADER: Shader = preload("res://assets/vfx/outline.gdshader")

## Her eye before the fight and between styles; above 1.0 it glows.
@export var calm_color: Color = Color(1.3, 0.9, 2.0)
@export var calm_outline: Color = Color(0.42, 0.32, 0.8)
@export var outline_brightness: float = 1.0
@export var eye_brightness: float = 2.2
## The eye while she is open to a hit, as a fraction of its color.
@export var spent_brightness: float = 0.35

var pose: StringName = &"idle":
	set(value):
		if value == pose:
			return
		pose = value
		if is_node_ready():
			_body.play(pose)

## Open to a hit: her eye line dims.
var spent: bool = false:
	set(value):
		spent = value
		_update_eye()

var _color: Color = Color.WHITE
var _styled: bool = false

@onready var _outline: SpriteOverlay = $Outline
@onready var _body: AnimatedSprite2D = $Body
@onready var _mask: SpriteOverlay = $Mask
@onready var _crack: SpriteOverlay = $Crack
@onready var _eye: SpriteOverlay = $Eye
@onready var _beam: SwapBeam = $SwapBeam
@onready var _fallen_mask: Sprite2D = $FallenMask


func _ready() -> void:
	var material := ShaderMaterial.new()
	material.shader = OUTLINE_SHADER
	_outline.material = material
	reset()


func get_body() -> AnimatedSprite2D:
	return _body


## Takes on a style: the beam flashes and her outline and eye change color.
func take_style(color: Color) -> void:
	_color = color
	_styled = true
	_outline.self_modulate = Color(color.r * outline_brightness, color.g * outline_brightness, color.b * outline_brightness)
	_update_eye()
	_beam.set_color(color)
	_beam.play()


func set_cracked(cracked: bool) -> void:
	_crack.visible = cracked


func get_outline_color() -> Color:
	return _outline.self_modulate


func is_cracked() -> bool:
	return _crack.visible


func is_masked() -> bool:
	return _mask.visible


func reset() -> void:
	_styled = false
	spent = false
	_outline.self_modulate = calm_outline
	_mask.show()
	_eye.show()
	_fallen_mask.hide()
	set_cracked(false)
	pose = &"idle"


## The mask slips off and drops to the floor in front of her.
func drop_mask() -> void:
	_outline.self_modulate = calm_outline
	_mask.hide()
	_crack.hide()
	_eye.hide()
	_fallen_mask.show()
	var fall := create_tween().set_parallel()
	fall.tween_property(_fallen_mask, "position", Vector2(18, 17), 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_property(_fallen_mask, "rotation", PI / 2.0, 0.45)
	fall.chain().tween_callback(mask_landed.emit)


func _update_eye() -> void:
	if not is_node_ready():
		return
	var color: Color = calm_color
	if _styled:
		color = Color(_color.r * eye_brightness, _color.g * eye_brightness, _color.b * eye_brightness)
	if spent:
		color *= spent_brightness
	color.a = 1.0
	_eye.self_modulate = color
