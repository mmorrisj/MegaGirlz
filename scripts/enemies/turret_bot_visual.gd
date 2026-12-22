class_name TurretBotVisual
extends Node2D
## The turret bot's look, from its sprite sheets (assets/enemies/turret_bot,
## built from turret_bot.aseprite). Faces right; the turret flips it with
## scale.x. Its origin is the body's center, 6 px above the ground.
##
## The glow overlay (eye, heat vents and muzzle flash) follows the body's
## animation and is drawn white in the source, so it can be tinted here: it
## brightens while a shot charges.

## Above 1.0 so the eye glows with HDR glow.
@export var eye_color: Color = Color(2.4, 0.7, 0.4)
## How much brighter the glow gets at the end of a charge.
@export var charge_brightness: float = 1.6

## 0 when idle, rising to 1 as a shot charges. Picks the frame of the charge
## animation, so the vents fill up in step with the shot.
var charge: float = 0.0:
	set(value):
		if not is_equal_approx(value, charge):
			charge = value
			_update_charge()

@onready var _body: AnimatedSprite2D = $Body
@onready var _glow: AnimatedSprite2D = $Glow


func _ready() -> void:
	_body.animation_finished.connect(func() -> void: _body.play(&"idle"))
	_body.play(&"idle")
	_update_charge()


## Plays the muzzle flash and recoil of a shot, then goes back to idle.
func play_fire() -> void:
	_body.play(&"fire")


func _update_charge() -> void:
	if not is_node_ready():
		return
	var glow: Color = eye_color * (1.0 + charge * charge_brightness)
	glow.a = 1.0
	_glow.self_modulate = glow
	if charge > 0.0:
		_body.animation = &"charge"
		_body.pause()
		var frames: int = _body.sprite_frames.get_frame_count(&"charge")
		_body.frame = mini(int(charge * frames), frames - 1)
	elif _body.animation == &"charge":
		_body.play(&"idle")
