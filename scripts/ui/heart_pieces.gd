class_name HeartPieces
extends Node2D
## The Heart from the story, in the three pieces Hush broke it into. Each
## stage holds one (StageInfo.heart_piece). Pieces not won back yet show as
## a dark, empty shape if `show_empty` is on.

## A piece has landed in its place (see fly_in).
signal landed

enum Piece { LEFT, RIGHT, BOTTOM }

## Above 1.0 glows with HDR glow.
@export var color: Color = Color(1.7, 0.3, 0.55)
@export var empty_color: Color = Color(0.2, 0.14, 0.26)
@export var show_empty: bool = false
## Screen pixels per heart pixel. Whole numbers only, so it stays crisp.
@export_range(1, 8) var pixel_scale: int = 4

@onready var _empty: PixelShape = $Empty
@onready var _pieces: Array[PixelShape] = [$Left, $Right, $Bottom]


func _ready() -> void:
	_empty.visible = show_empty
	_empty.color = empty_color
	_empty.pixel_scale = pixel_scale
	for piece in _pieces:
		piece.color = color
		piece.pixel_scale = pixel_scale


## The three pieces, in the order of Piece.
func get_pieces() -> Array[PixelShape]:
	return _pieces


## Shows only the pieces in `won` (values of Piece).
func show_pieces(won: Array[int]) -> void:
	for i in _pieces.size():
		_pieces[i].visible = won.has(i)


func is_whole() -> bool:
	return _pieces.all(func(piece: PixelShape) -> bool: return piece.visible)


## Moves a piece from `offset` (from its place) into its place, where it
## flashes. Hidden for `delay` seconds first.
func fly_in(index: int, offset: Vector2, delay: float, seconds: float) -> void:
	var piece: PixelShape = _pieces[index]
	piece.position = offset
	piece.hide()
	var flight: Tween = create_tween()
	flight.tween_interval(delay)
	flight.tween_callback(piece.show)
	flight.tween_property(piece, "position", Vector2.ZERO, seconds) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	flight.tween_callback(landed.emit)
	flight.tween_property(piece, "modulate", Color.WHITE, 0.4).from(Color(2.5, 2.5, 2.5))


## Beats slowly until the node is freed.
func beat(seconds: float) -> void:
	var pulse: Tween = create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	pulse.tween_property(self, "modulate", Color(0.7, 0.7, 0.7), seconds / 2.0)
	pulse.tween_property(self, "modulate", Color.WHITE, seconds / 2.0)
