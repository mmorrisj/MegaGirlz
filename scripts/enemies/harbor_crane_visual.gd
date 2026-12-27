class_name HarborCraneVisual
extends Node2D
## The harbor crane's look, from its sprite sheets
## (assets/enemies/harbor_crane, built from harbor_crane.aseprite): the cab
## on its rail, the claw on its cable, and the beam of light down to the deck
## that shows where an attack will land.

## Above 1.0 so the window, claw light and beam glow with HDR glow.
@export var light_color: Color = Color(0.7, 2.2, 1.7)
## How much brighter the light gets by the end of a warning.
@export var warn_brightness: float = 1.6
## Light while the claw is stuck or it sleeps, as a fraction of light_color.
@export var dim_brightness: float = 0.45
## How solid the beam is while it carries, and by the end of a warning.
@export_range(0.0, 1.0) var beam_alpha: float = 0.12
@export_range(0.0, 1.0) var beam_warn_alpha: float = 0.4
## The winch the cable comes out of, and the top of the claw, from the
## middle of each.
@export var winch_offset: float = 17.0
@export var claw_top_offset: float = 18.0

## 0 normally, rising to 1 through a warning.
var warning: float = 0.0:
	set(value):
		warning = value
		_update_light()

@onready var _cab: AnimatedSprite2D = $Cab
@onready var _cab_glow: AnimatedSprite2D = $CabGlow
@onready var _claw: AnimatedSprite2D = $"../Claw/Sprite"
@onready var _claw_glow: AnimatedSprite2D = $"../Claw/Glow"
@onready var _cable: Line2D = $Cable
@onready var _beam: Line2D = $Beam
@onready var _beam_end: Line2D = $Beam/End


func _ready() -> void:
	_beam.hide()
	play(&"stuck")


## idle, warn, slam, stuck (also asleep) or carry.
func play(animation: StringName) -> void:
	if _cab.animation != animation or not _cab.is_playing():
		_cab.play(animation)
		_claw.play(animation)
	_update_light()


func set_claw_height(y: float) -> void:
	_cable.points = PackedVector2Array([Vector2(0, winch_offset), Vector2(0, maxf(y - claw_top_offset, winch_offset))])


## Shows the beam, from the claw to the deck `y` below the cab.
func show_beam(y: float) -> void:
	_beam.points = PackedVector2Array([Vector2(0, _claw.get_parent().position.y), Vector2(0, y)])
	_beam_end.position.y = y
	_beam.show()


func hide_beam() -> void:
	_beam.hide()


func _update_light() -> void:
	if not is_node_ready():
		return
	var brightness: float = dim_brightness if _cab.animation == &"stuck" else 1.0 + warning * warn_brightness
	var glow: Color = light_color * brightness
	glow.a = 1.0
	_cab_glow.self_modulate = glow
	_claw_glow.self_modulate = glow
	_beam.default_color = Color(light_color, lerpf(beam_alpha, beam_warn_alpha, warning))
	_beam_end.default_color = glow
