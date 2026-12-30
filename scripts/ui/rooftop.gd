class_name Rooftop
extends Node2D
## The top of the skyscraper with the sisters on it, standing still with
## their hair in the wind. The title shows it at sunset; the credits show it
## at sunrise. Hush stands with them once she has been brought home.

@export var with_hush: bool = false:
	set(value):
		with_hush = value
		if is_node_ready():
			_apply()
@export var is_sunrise: bool = false:
	set(value):
		is_sunrise = value
		if is_node_ready():
			_apply()
@export var sunset_sky: Texture2D = preload("res://assets/backgrounds/neon_city/sky.png")
@export var sunrise_sky: Texture2D = preload("res://assets/backgrounds/neon_city/sky_sunrise.png")
## The buildings by morning light.
@export var morning_light: Color = Color(1.25, 1.12, 1.2)

@onready var _sisters: Node2D = $Sisters
@onready var _sky: Sprite2D = $Background/Sky/Texture
@onready var _sun: Sprite2D = $Background/Sun


func _ready() -> void:
	for child in _sisters.get_children():
		if child is Sister:
			child.hold_still()
	_apply()


## Lifts the sun `height` pixels over `seconds`.
func raise_sun(height: float, seconds: float) -> void:
	var place: float = _sun.position.y
	var rise: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	rise.tween_method(func(y: float) -> void: _sun.position.y = roundf(y), place, place - height, seconds)


func _apply() -> void:
	($Sisters/Hush as CanvasItem).visible = with_hush
	($Sisters/HushHair as CanvasItem).visible = with_hush
	_sky.texture = sunrise_sky if is_sunrise else sunset_sky
	_sun.visible = is_sunrise
	for layer: CanvasItem in [$Background/Skyline/Texture, $Background/Buildings/Texture]:
		layer.modulate = morning_light if is_sunrise else Color.WHITE
