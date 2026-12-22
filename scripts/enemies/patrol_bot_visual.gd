class_name PatrolBotVisual
extends Node2D
## The patrol bot's look, from its sprite sheets (assets/enemies/patrol_bot,
## built from patrol_bot.aseprite). Faces right; the bot flips it with
## scale.x. Its origin is the body's center, 6 px above the feet.
##
## The glow overlay (eye and antenna tip) follows the body's animation and is
## drawn white in the source, so it can be tinted here.

## Above 1.0 so the eye glows with HDR glow.
@export var eye_color: Color = Color(2.4, 0.6, 0.35)

var walking: bool = true:
	set(value):
		if value != walking:
			walking = value
			_update_pose()

@onready var _body: AnimatedSprite2D = $Body
@onready var _glow: AnimatedSprite2D = $Glow


func _ready() -> void:
	_glow.self_modulate = eye_color
	_update_pose()


func _update_pose() -> void:
	if is_node_ready():
		_body.play(&"walk" if walking else &"idle")
