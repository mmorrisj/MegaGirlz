class_name OpeningStory
extends Node2D
## The story, told before the title when the game starts: a few lines typed
## out under the night city, while the Heart shines, then breaks into three
## and leaves the city dark. The title's climb up the tower follows it.
##
## Each line lasts a whole number of the song's bars, and the song is kept in
## step with the story.

## The story is over, or a button skipped it.
signal finished(skipped: bool)

## One screen of text each; "|" starts a new row.
@export var lines: PackedStringArray = []
## How many bars of the song each line stays for.
@export var line_bars: PackedInt32Array = []
## Letters typed each second.
@export var typing_speed: float = 26.0
## Seconds of black before the title.
@export var fade_time: float = 0.5
@export_group("Moments")
## The line, counting from 0, on which the Heart breaks.
@export var break_line: int = 2
@export var dark_city: Color = Color(0.16, 0.16, 0.3)
@export var dark_sky: Color = Color(0.45, 0.4, 0.6)
## Where each piece of the Heart flies, from the middle.
@export var piece_flights: PackedVector2Array = [Vector2(-300, -60), Vector2(300, -60), Vector2(0, -190)]
## Built during the story, so the title starts without a pause.
@export var next_song: ChiptuneSong

const STEPS_PER_BAR: int = 16

var _is_over: bool = false
var _elapsed: float = 0.0
var _input: PlayerInput = null

@onready var _rows: Array[Node] = $Text.get_children()
@onready var _sky: CanvasItem = $City/Sky
@onready var _buildings: Array[CanvasItem] = [$City/Skyline, $City/Buildings]
@onready var _heart: HeartPieces = $Heart
@onready var _fade: ColorRect = $Fade
@onready var _music: MusicPlayer = $Music


func _ready() -> void:
	_input = PlayerManager.get_input(0)
	if next_song:
		next_song.prepare()
	var story: Tween = _tween()
	for i in lines.size():
		story.tween_callback(_show_line.bind(i))
		story.tween_interval(line_bars[i] * get_bar_seconds() - (fade_time if i == lines.size() - 1 else 0.0))
	story.tween_property(_fade, "color:a", 1.0, fade_time).from(0.0)
	story.tween_callback(_finish.bind(false))
	_heart.beat(get_bar_seconds() / 2.0)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_music.keep_time(_elapsed)
	if _input and _input.is_any_just_pressed():
		_finish(true)


## Seconds the story has run.
func get_elapsed() -> float:
	return _elapsed


func get_bar_seconds() -> float:
	return _music.song.step_seconds() * STEPS_PER_BAR


## Seconds from the start to when line `index` appears.
func get_line_start(index: int) -> float:
	var bars: int = 0
	for i in index:
		bars += line_bars[i]
	return bars * get_bar_seconds()


## Runs on physics time, so it keeps pace with the game, not the screen.
func _tween() -> Tween:
	return create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)


func _finish(skipped: bool) -> void:
	if _is_over:
		return
	_is_over = true
	finished.emit(skipped)


func _show_line(index: int) -> void:
	var texts: PackedStringArray = lines[index].split("|")
	var typing: Tween = _tween()
	for i in _rows.size():
		var row: PixelLabel = _rows[i]
		row.text = texts[i] if i < texts.size() else ""
		row.visible_characters = 0
		typing.tween_property(row, "visible_characters", row.text.length(), row.text.length() / typing_speed)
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


func _set_lights(is_on: bool) -> void:
	_sky.modulate = Color.WHITE if is_on else dark_sky
	for layer in _buildings:
		layer.modulate = Color.WHITE if is_on else dark_city
