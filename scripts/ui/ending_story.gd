class_name EndingStory
extends StoryScreen
## The ending, told after Hush is beaten: her mask falls, the three give her a
## spark each, the Heart mends and the city lights up again, and the sun
## rises. The rooftop and the credits (CreditsScreen) follow it.

## The lines, counting from 0, on which each thing happens.
@export var mask_line: int = 0
@export var spark_line: int = 1
@export var heart_line: int = 2
@export var sunrise_line: int = 3

@onready var _hush: HushVisual = $Hush
@onready var _sunrise: CanvasItem = $City/Sunrise


func _ready() -> void:
	super()
	_set_lights(false)
	_heart.hide()
	_sunrise.modulate.a = 0.0
	_hush.set_cracked(true)


func _on_line_shown(index: int) -> void:
	match index:
		mask_line:
			_tween().tween_callback(_hush.drop_mask).set_delay(get_bar_seconds() * 0.75)
		spark_line:
			var sparks := SparkFlight.new()
			add_child(sparks)
			# From the sky, so they stay clear of the words.
			sparks.fly(Vector2(240, -20), _hush.position, get_bar_seconds())
			sparks.arrived.connect(_on_sparks_arrived)
		heart_line:
			_mend_heart()
		sunrise_line:
			_tween().tween_property(_sunrise, "modulate:a", 1.0, get_bar_seconds())


## Her own light, at last.
func _on_sparks_arrived() -> void:
	_tween().tween_property(_hush, "modulate", Color.WHITE, 0.6).from(Color(2.4, 2.4, 2.4))


func _mend_heart() -> void:
	_hush.hide()
	_heart.show()
	var pieces: Array[PixelShape] = _heart.get_pieces()
	var flight: Tween = _tween().set_parallel()
	for i in pieces.size():
		flight.tween_property(pieces[i], "position", Vector2.ZERO, get_bar_seconds() / 2.0) \
				.from(piece_flights[i]).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	flight.chain().tween_callback(_on_heart_whole)


func _on_heart_whole() -> void:
	_heart.beat(get_bar_seconds() / 2.0)
	for layer: CanvasItem in [_sky, _buildings[0], _buildings[1]]:
		_tween().tween_property(layer, "modulate", Color.WHITE, get_bar_seconds() / 2.0)
