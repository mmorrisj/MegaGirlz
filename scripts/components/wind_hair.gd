class_name WindHair
extends Node2D
## A lock of hair streaming in the wind, drawn one whole pixel at a time so
## it matches the sprites. A ripple travels from the root (this node's
## position) to the tip, and slow gusts lift the lock and let it sag again.
##
## Place it behind the sister, with its root inside her hair.

## Whose hair it is: it takes her hair color, in the same three shades.
@export var sister: Sister
## Pixels from root to tip.
@export_range(4, 60) var length: int = 22
## Pixels across at the root. It narrows to 1 at the tip.
@export_range(1, 12) var thickness: int = 5
## Seconds this lock runs ahead of the others, so they don't move as one.
@export var offset: float = 0.0
@export_group("Wind")
## Which way it blows: -1 to the left, 1 to the right.
@export_enum("Left:-1", "Right:1") var direction: int = -1
## Ripples passing down the lock each second.
@export var ripple_speed: float = 3.6
## How far the tip swings up and down, in pixels.
@export var ripple_height: float = 7.0
## Seconds from one gust to the next.
@export var gust_time: float = 1.7
## How far the tip hangs below the root between gusts, in pixels.
@export var sag: float = 5.0

## Pixels from one ripple to the next.
const RIPPLE_LENGTH: float = 26.0
## A second, quicker ripple on top, so the hair whips about instead of
## swinging evenly: its speed, length and height next to the main one's.
const FLUTTER_SPEED: float = 1.7
const FLUTTER_LENGTH: float = 0.6
const FLUTTER_HEIGHT: float = 0.4

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Height of the lock's middle, `along` pixels from the root, at `time`.
## Negative is up.
func get_height(along: int, time: float) -> float:
	var t: float = time + offset
	var reach: float = float(along) / length
	var gust: float = 0.5 + 0.5 * sin(TAU * t / gust_time)
	var ripple: float = sin(TAU * (t * ripple_speed - along / RIPPLE_LENGTH))
	ripple += FLUTTER_HEIGHT * sin(TAU * (t * ripple_speed * FLUTTER_SPEED - along / (RIPPLE_LENGTH * FLUTTER_LENGTH)))
	# Squared, so the root stays put and the tip moves most.
	return ripple * ripple_height * reach * (0.7 + 0.3 * gust) + sag * reach * reach * (1.0 - gust)


func _draw() -> void:
	var light: Color = sister.hair_color if sister else Color.WHITE
	var mid: Color = light.darkened(0.3)
	var dark: Color = light.darkened(0.55)
	var last_top: int = 0
	var last_bottom: int = 0
	for along in length:
		var reach: float = float(along) / length
		var across: int = maxi(1, roundi(thickness * (1.0 - reach * reach)))
		var top: int = roundi(get_height(along, _time) - across / 2.0)
		var bottom: int = top + across - 1
		if along > 0:
			# On a steep ripple, reach back to the previous column, so a
			# thin tip stays one strand instead of breaking into dots.
			top = mini(top, last_bottom)
			bottom = maxi(bottom, last_top)
		last_top = top
		last_bottom = bottom
		across = bottom - top + 1
		for i in across:
			var shade: Color = mid
			if i == across - 1 and across > 1:
				shade = dark
			elif i < ceili(across / 3.0):
				shade = light
			draw_rect(Rect2(along * direction, top + i, 1, 1), shade)
