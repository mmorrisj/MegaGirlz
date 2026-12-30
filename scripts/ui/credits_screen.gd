class_name CreditsScreen
extends Node2D
## The end of the game: all four sisters on the rooftop at sunrise, with the
## credits rolling beside them. Any button ends it. It carries on the song of
## the story before it (EndingStory).

signal finished

## One row each. "=" in front makes it a heading; an empty row is a gap.
@export var rows: PackedStringArray = []
## The last rows stay in the middle of the screen: how many.
@export var closing_rows: int = 2
## Pixels the credits climb each second.
@export var roll_speed: float = 20.0
@export var row_height: int = 13
@export var name_color: Color = Color(0.95, 0.97, 1.0)
@export var heading_color: Color = Color(1.0, 0.86, 0.5)
## Rows drawn in a color of their own, such as the sisters' names.
@export var special_colors: Dictionary[String, Color] = {}
## Seconds the closing rows stay, and the fade in and out.
@export var closing_time: float = 5.0
@export var fade_time: float = 0.8

## Where in the song to start, in seconds. Set it before adding the screen.
var song_from: float = 0.0

var _is_over: bool = false
var _offset: float = 0.0
var _input: PlayerInput = null

@onready var _rooftop: Rooftop = $Rooftop
@onready var _roll: Node2D = $Roll
@onready var _fade: ColorRect = $Fade
@onready var _music: MusicPlayer = $Music


func _ready() -> void:
	_input = PlayerManager.get_input(0)
	for i in rows.size():
		if rows[i].is_empty():
			continue
		var row := PixelLabel.new()
		row.text = rows[i].trim_prefix("=")
		row.color = heading_color if rows[i].begins_with("=") else special_colors.get(row.text, name_color)
		row.position.y = i * row_height
		_roll.add_child(row)
	_music.play_from(song_from)
	_offset = _roll.position.y
	_rooftop.raise_sun(70.0, get_roll_seconds())
	var show_roof: Tween = _tween()
	show_roof.tween_property(_fade, "color:a", 0.0, fade_time).from(1.0)
	var ending: Tween = _tween()
	ending.tween_interval(get_roll_seconds() + closing_time)
	ending.tween_callback(_music.fade_out.bind(fade_time))
	ending.tween_property(_fade, "color:a", 1.0, fade_time)
	ending.tween_callback(_finish)


func _physics_process(delta: float) -> void:
	# Whole pixels, so the letters don't shimmer.
	_offset = maxf(_offset - roll_speed * delta, _get_resting_place())
	_roll.position.y = roundf(_offset)
	if _input and _input.is_any_just_pressed():
		_finish()


## Seconds until the closing rows are in place.
func get_roll_seconds() -> float:
	return (_offset - _get_resting_place()) / roll_speed


## Where the roll is with its closing rows in the middle of the screen.
func _get_resting_place() -> float:
	return 135.0 - (rows.size() - (closing_rows + 1) / 2.0) * row_height


func _tween() -> Tween:
	return create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)


func _finish() -> void:
	if _is_over:
		return
	_is_over = true
	finished.emit()
