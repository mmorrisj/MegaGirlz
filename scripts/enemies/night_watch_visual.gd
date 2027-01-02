class_name NightWatchVisual
extends Node2D
## The Night Watch's look, from its sprite sheets (assets/enemies/night_watch,
## built from night_watch.aseprite). Faces right; the boss flips it with
## scale.x. Its origin is the middle of its feet, on the ground.
##
## Three overlays follow the body and are drawn white in the source, so they
## can be tinted here: the lens of its lamp, the batteries on its back and
## Dirge's mark.

## Where the lens is in each pose, from its feet, facing right.
const LENS: Dictionary[StringName, Vector2] = {
	&"walk": Vector2(13, -98), &"lock": Vector2(20, -94), &"charge": Vector2(29, -95),
	&"flare": Vector2(10, -96), &"dizzy": Vector2(27, -81), &"kneel": Vector2(19, -68),
	&"rise": Vector2(14, -76),
}

## Above 1.0 so they glow.
@export var lamp_color: Color = Color(1.9, 1.75, 1.1)
@export var alarm_color: Color = Color(2.4, 0.3, 0.25)
@export var dark_color: Color = Color(0.1, 0.13, 0.14)
@export var battery_color: Color = Color(0.45, 2.0, 0.75)
@export var mark_color: Color = Color(1.1, 0.5, 2.2)

var pose: StringName = &"kneel":
	set(value):
		if value != pose:
			pose = value
			_body.play(pose)

## The lens: dark, its light, or red.
var lamp: Color = Color.BLACK:
	set(value):
		lamp = value
		_lens.self_modulate = value

@onready var _body: AnimatedSprite2D = $Body
@onready var _lens: AnimatedSprite2D = $Lens
@onready var _batteries: AnimatedSprite2D = $Batteries
@onready var _mark: AnimatedSprite2D = $Mark


func _ready() -> void:
	_body.play(pose)
	lamp = dark_color
	_batteries.self_modulate = battery_color
	show_mark(true)


func show_mark(shown: bool) -> void:
	_mark.self_modulate = mark_color if shown else dark_color


func get_lens() -> Vector2:
	return LENS[pose] * Vector2(scale.x, 1.0)
