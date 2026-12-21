class_name GuardianBotVisual
extends Node2D
## The Magic Cliffs boss's look, from its sprite sheets
## (assets/enemies/guardian_bot, built from guardian_bot.aseprite). Faces
## right; the boss flips it with scale.x. Its origin is the body's center,
## 16 px above the ground.
##
## Two overlays follow the body's animation and are drawn white in the
## source so they can be tinted here: the shoulder stripes (red once it gets
## angry) and the glow (visor, chest core and cannon, in its eye color,
## brightening while a volley charges).

@export var stripe_color: Color = Color(0.24, 0.27, 0.36)
@export var angry_color: Color = Color(0.85, 0.2, 0.17)
## Above 1.0 so the glow blooms with HDR glow.
@export var eye_color: Color = Color(2.6, 0.9, 0.35)
@export var charge_brightness: float = 1.8
## Glow while dazed, as a fraction of eye_color.
@export var dazed_brightness: float = 0.3

## 0 when idle, rising to 1 as a volley charges.
var charge: float = 0.0:
	set(value):
		if not is_equal_approx(value, charge):
			charge = value
			_update_tints()

var angry: bool = false:
	set(value):
		if value != angry:
			angry = value
			_update_tints()

## Briefly off balance after a landing: the glow dims (Gigi's opening).
var dazed: bool = false:
	set(value):
		if value != dazed:
			dazed = value
			_update_tints()

## The looping pose: idle, charge, rise or fall. A shot plays "fire" once
## over it, then the pose resumes.
var pose: StringName = &"idle":
	set(value):
		if value == pose:
			return
		pose = value
		if is_node_ready() and not _is_firing():
			_body.play(pose)

@onready var _body: AnimatedSprite2D = $Body
@onready var _stripes: AnimatedSprite2D = $Stripes
@onready var _glow: AnimatedSprite2D = $Glow


func _ready() -> void:
	_body.animation_finished.connect(func() -> void: _body.play(pose))
	_body.play(pose)
	_update_tints()


func get_body() -> AnimatedSprite2D:
	return _body


## Plays the recoil and muzzle flash of one shot.
func play_fire() -> void:
	_body.play(&"fire")


func _is_firing() -> bool:
	return _body.animation == &"fire" and _body.is_playing()


func _update_tints() -> void:
	if not is_node_ready():
		return
	_stripes.self_modulate = angry_color if angry else stripe_color
	var glow: Color = eye_color * (1.0 + charge * charge_brightness)
	if dazed:
		glow = eye_color * dazed_brightness
	glow.a = 1.0
	_glow.self_modulate = glow
