class_name ShieldBotVisual
extends Node2D
## The shield bot's look, from its sprite sheets (assets/enemies/shield_bot,
## built from shield_bot.aseprite). Faces right; the bot flips it with
## scale.x. Its origin is the body's center, 6 px above the feet.

## Above 1.0 so the eye glows with HDR glow.
@export var eye_color: Color = Color(2.2, 0.9, 0.3)
## How much brighter the eye gets by the end of the warning.
@export var warn_brightness: float = 1.8

## 0 normally, rising to 1 through the warning before a shove.
var warning: float = 0.0:
	set(value):
		warning = value
		_update_glow()

@onready var _body: AnimatedSprite2D = $Body
@onready var _shield: AnimatedSprite2D = $Shield
@onready var _glow: AnimatedSprite2D = $Glow


func _ready() -> void:
	play(&"walk")
	_update_glow()


func play(animation: StringName) -> void:
	if _body.animation != animation:
		_body.play(animation)


func drop_shield() -> void:
	_shield.hide()


func _update_glow() -> void:
	if not is_node_ready():
		return
	var glow: Color = eye_color * (1.0 + warning * warn_brightness)
	glow.a = 1.0
	_glow.self_modulate = glow
