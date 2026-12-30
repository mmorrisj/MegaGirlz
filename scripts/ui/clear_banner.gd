class_name ClearBanner
extends CanvasLayer
## "STAGE CLEAR", with the piece of the Heart the stage was hiding rising into
## its place. The level hides it at the start and shows it once the stage is won.

## The same piece as the stage's StageInfo.heart_piece.
@export var piece: HeartPieces.Piece = HeartPieces.Piece.LEFT
## How far below its place the piece rises from, in pixels.
@export var rise: float = 28.0
@export var rise_time: float = 0.9

@onready var _heart: HeartPieces = $Heart


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)
	_heart.show_pieces([piece])


func _on_visibility_changed() -> void:
	if visible:
		_heart.fly_in(piece, Vector2(0.0, rise), 0.3, rise_time)
