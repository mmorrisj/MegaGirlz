class_name OpeningStory
extends StoryScreen
## The story, told before the title when the game starts: the Heart shines,
## then breaks into three and leaves the city dark. The title's climb up the
## tower follows it.

## The line, counting from 0, on which the Heart breaks.
@export var break_line: int = 2


func _ready() -> void:
	super()
	_heart.beat(get_bar_seconds() / 2.0)


func _on_line_shown(index: int) -> void:
	if index == break_line:
		_break_heart()


func _break_heart() -> void:
	# The lights stutter twice before they go.
	var lights: Tween = _tween()
	for is_dark: bool in [true, false, true, false, true]:
		lights.tween_callback(_set_lights.bind(not is_dark))
		lights.tween_interval(0.12)
	var flight: Tween = _tween().set_parallel()
	var pieces: Array[PixelShape] = _heart.get_pieces()
	for i in pieces.size():
		var piece: PixelShape = pieces[i]
		# It cracks open first, hangs there, then the pieces are gone.
		flight.tween_property(piece, "position", piece.position + piece_flights[i].normalized() * 7.0, 0.15)
		flight.tween_property(piece, "position", piece.position + piece_flights[i], 1.1) \
				.set_delay(get_bar_seconds() / 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	flight.chain().tween_callback(_heart.hide)
