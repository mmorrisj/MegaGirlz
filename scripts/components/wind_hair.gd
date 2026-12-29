class_name WindHair
extends Node2D
## A sister's hair streaming in the wind, drawn one whole pixel at a time so
## it matches the sprites. It is many thin strands lying over each other,
## rooted along her hairline and over the hair in her sprite, so the hair
## around her face moves too and the whole head reads as one mass.
##
## Every strand rides the same ripple, which travels downwind, so they move
## together like a flag; small delays between them keep it from looking
## stiff. Strands gather in threes into pointed locks. Place it in front of the sister, at her position.

## Whose hair it is: it takes her hair color, in the same three shades.
@export var sister: Sister
## One strand each, drawn in order: x and y of its root next to her origin,
## its length, and its thickness at the root, all in pixels.
@export var strands: Array[Vector4i] = []
@export_group("Wind")
## Which way it blows: -1 to the left, 1 to the right.
@export_enum("Left:-1", "Right:1") var direction: int = -1
## Ripples passing down the hair each second.
@export var ripple_speed: float = 3.4
## How far a long strand swings up and down, in pixels.
@export var ripple_height: float = 4.5
## Pixels it takes a strand to loosen up. Lower moves more near the face.
@export var stiffness: float = 14.0
## Seconds from one gust to the next.
@export var gust_time: float = 1.7
## How far a long strand sags between gusts, in pixels.
@export var sag: float = 4.0

## Pixels from one ripple to the next.
const RIPPLE_LENGTH: float = 26.0
## A second, quicker ripple on top, so the hair whips about instead of
## swinging evenly: its speed, length and height next to the main one's.
const FLUTTER_SPEED: float = 1.7
const FLUTTER_LENGTH: float = 0.6
const FLUTTER_HEIGHT: float = 0.4
## Seconds each strand trails the one before it.
const STRAND_DELAY: float = 0.018
## Strands in a lock. Their tips meet in a point.
const LOCK: int = 3

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## How far strand `index` is moved up (negative) or down at `along` pixels
## from its root, at `time`.
func get_sway(index: int, along: int, time: float) -> float:
	var t: float = time - index * STRAND_DELAY
	# Measured from her, not from the root, so neighbors ripple together.
	var downwind: float = along + strands[index].x * direction
	var looseness: float = 1.0 - exp(-along / stiffness)
	var gust: float = 0.5 + 0.5 * sin(TAU * t / gust_time)
	var ripple: float = sin(TAU * (t * ripple_speed - downwind / RIPPLE_LENGTH))
	ripple += FLUTTER_HEIGHT * sin(TAU * (t * ripple_speed * FLUTTER_SPEED - downwind / (RIPPLE_LENGTH * FLUTTER_LENGTH)))
	return looseness * (ripple * ripple_height * (0.7 + 0.3 * gust) + sag * looseness * (1.0 - gust))


func _draw() -> void:
	var light: Color = sister.hair_color if sister else Color.WHITE
	# Fills first, then the shading, so no strand hides the lines between
	# the locks.
	var spans: Array[PackedInt32Array] = []
	for index in strands.size():
		spans.append(_get_span(index))
		_fill(index, spans[index], light)
	for index in strands.size():
		if index % LOCK == LOCK - 1 or index == strands.size() - 1:
			_shade(index, spans[index], light.darkened(0.55))
		elif index % LOCK == 0:
			_shade(index, spans[index], light.darkened(0.3))


## The top and bottom row of each column of a strand, one after the other.
func _get_span(index: int) -> PackedInt32Array:
	var strand: Vector4i = strands[index]
	@warning_ignore("integer_division")
	var middle: int = mini(index / LOCK * LOCK + 1, strands.size() - 1)
	var gather: int = strands[middle].y - strand.y
	var span := PackedInt32Array()
	for along in strand.z:
		var reach: float = float(along) / strand.z
		var across: int = maxi(1, roundi(strand.w * (1.0 - reach * reach * reach)))
		var top: int = strand.y + roundi(get_sway(index, along, _time) + gather * reach * reach)
		var bottom: int = top + across - 1
		if along > 0:
			# On a steep ripple, reach back to the previous column, so a
			# thin tip stays one strand instead of breaking into dots.
			top = mini(top, span[-1])
			bottom = maxi(bottom, span[-2])
		span.append(top)
		span.append(bottom)
	return span


func _fill(index: int, span: PackedInt32Array, color: Color) -> void:
	var strand: Vector4i = strands[index]
	for along in strand.z:
		var top: int = span[along * 2]
		draw_rect(Rect2(strand.x + along * direction, top, 1, span[along * 2 + 1] - top + 1), color)


## Darkens the strand's lower edge, except right at the root.
func _shade(index: int, span: PackedInt32Array, color: Color) -> void:
	var strand: Vector4i = strands[index]
	for along in range(3, strand.z):
		draw_rect(Rect2(strand.x + along * direction, span[along * 2 + 1], 1, 1), color)
