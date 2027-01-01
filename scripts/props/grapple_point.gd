class_name GrapplePoint
extends Node2D
## A spot Lucy's rope can catch. Place it in open air: the rope needs a clear
## line to it. Found through a group, so levels need no wiring.
##
## A dark medallion with a ring in Lucy's orange, so it stands out against
## both sky and leaves. While Lucy could catch it right now, it glows
## brighter, pulses faster and shows an outer ring, so players can see when
## the ability button will work.

const GROUP: StringName = &"grapple_points"

## The medallion, centered on the point: O dark, R ring, C glowing core.
const MEDALLION: Array[String] = [
	"...OOOOO...",
	"..ORRRRRO..",
	".ORROOORRO.",
	"ORROOOOORRO",
	"OROOOCOOORO",
	"OROOCCCOORO",
	"OROOOCOOORO",
	"ORROOOOORRO",
	".ORROOORRO.",
	"..ORRRRRO..",
	"...OOOOO...",
]
const OUTER_RADIUS: float = 8.0
## The outer ring is open at the diagonals: only pixels this close to an
## axis are drawn.
const OUTER_ARC: int = 4

@export var outline_color: Color = Color(0.09, 0.07, 0.13)
## Above 1.0 so the ring and core glow with HDR glow.
@export var ring_color: Color = Color(1.5, 0.75, 0.1)
@export var core_color: Color = Color(2.2, 1.9, 1.2)
## How much brighter the ring and core are while Lucy could catch it.
@export var highlight_brightness: float = 1.8
## Pulses per second: a slow glimmer, and faster while highlighted.
@export var idle_pulse_speed: float = 0.6
@export var pulse_speed: float = 3.0

## Off: the rope goes right past it, e.g. while it moves too fast.
var catchable: bool = true

var _highlighted: bool = false
## Lucy hangs from it.
var _held: bool = false
var _pulse_time: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)


func is_highlighted() -> bool:
	return _highlighted


func is_held() -> bool:
	return _held


func set_held(held: bool) -> void:
	_held = held


func set_highlighted(highlighted: bool) -> void:
	if highlighted == _highlighted:
		return
	_highlighted = highlighted
	_pulse_time = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_pulse_time += delta
	var speed: float = pulse_speed if _highlighted else idle_pulse_speed
	var pulse: float = 0.87 + 0.13 * sin(_pulse_time * TAU * speed)
	self_modulate = Color(pulse, pulse, pulse)


func _draw() -> void:
	var brightness: float = highlight_brightness if _highlighted else 1.0
	var colors: Dictionary[String, Color] = {
		"O": outline_color,
		"R": _brighten(ring_color, brightness),
		"C": _brighten(core_color, brightness),
	}
	var half: int = MEDALLION.size() / 2
	for y in MEDALLION.size():
		for x in MEDALLION[y].length():
			var pixel: String = MEDALLION[y][x]
			if colors.has(pixel):
				draw_rect(Rect2(x - half, y - half, 1, 1), colors[pixel])
	if _highlighted:
		_draw_outer_ring(colors["R"])


func _draw_outer_ring(color: Color) -> void:
	var reach: int = ceili(OUTER_RADIUS)
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			if roundi(Vector2(x, y).length()) == int(OUTER_RADIUS) and mini(absi(x), absi(y)) <= OUTER_ARC:
				draw_rect(Rect2(x, y, 1, 1), color)


func _brighten(color: Color, brightness: float) -> Color:
	return Color(color.r * brightness, color.g * brightness, color.b * brightness)
