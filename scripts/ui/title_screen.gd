class_name TitleScreen
extends Node2D
## The title: the sisters on a skyscraper at sunset, their hair in the wind,
## with the game's name, a stripe for each sister in her color, and a START /
## OPTIONS / QUIT menu for player 1. With progress saved there is a NEW GAME
## too, which asks before it clears it.
##
## When the game starts it opens like an old console game: the camera climbs
## the skyscraper as the music builds, and the name lands on the beat the
## tune kicks in. Any button skips to the menu. The camera ends at the
## scene's own origin, so what you see in the editor is the final picture.

signal start_requested
signal quit_requested
## NEW GAME was chosen and confirmed.
signal new_game_requested

## Whether to play the opening. Set it before adding the screen to the tree.
@export var play_opening: bool = false
## Whether Hush stands with the others. Set it before adding the screen too.
@export var with_hush: bool = false
## Whether there is progress to clear. Set it before adding the screen too.
@export var has_progress: bool = false
@export_group("Opening")
## How far below the roof the camera starts, in pixels.
@export var climb_height: float = 1040.0
## Seconds the camera waits before it starts to climb.
@export var climb_delay: float = 0.9
## Seconds of stillness on the roof before the name appears.
@export var roof_pause: float = 0.5
## Seconds from the name to the menu.
@export var menu_delay: float = 0.9
@export_range(0.0, 1.0) var name_shake: float = 0.7

var _opening: Tween = null
## Seconds the opening has run.
var _elapsed: float = 0.0

@onready var _camera: ShakeCamera = $Camera
@onready var _name: Node2D = $Name
@onready var _flash: ColorRect = $Flash
@onready var _menu: PixelMenu = $Menu
@onready var _hint: PixelLabel = $Hint
@onready var _options: OptionsMenu = $OptionsMenu
@onready var _new_game: ConfirmMenu = $NewGameMenu
@onready var _music: MusicPlayer = $Music


## Before the menu is ready, which is when it builds its rows.
func _enter_tree() -> void:
	if not has_progress:
		return
	var menu: PixelMenu = $Menu
	menu.options = ["START", "NEW GAME", "OPTIONS", "QUIT"]
	# Room for the fourth row above the hint.
	menu.position.y -= 22


func _ready() -> void:
	_menu.input = PlayerManager.get_input(0)
	_menu.chosen.connect(_on_chosen)
	_options.closed.connect(_show_menu.bind(true))
	_new_game.closed.connect(_show_menu.bind(true))
	_new_game.confirmed.connect(new_game_requested.emit)
	_flash.hide()
	($Rooftop as Rooftop).with_hush = with_hush
	if play_opening:
		_start_opening()
	else:
		_music.skip_intro()


func _physics_process(delta: float) -> void:
	if is_opening():
		_elapsed += delta
		_music.keep_time(_elapsed)
		# The song itself is the clock here: the game's own can run a few
		# frames ahead of it, enough to hear.
		if not _name.visible and _music.get_heard_seconds() >= _music.song.get_intro_seconds():
			_show_name()
	# Deferred, so the menu isn't there yet when it would read this same
	# press as choosing START.
	if is_opening() and _menu.input and _menu.input.is_any_just_pressed():
		_skip_opening.call_deferred()


func is_opening() -> bool:
	return _opening != null


func _start_opening() -> void:
	_name.hide()
	_menu.hide()
	_hint.hide()
	_set_climb(climb_height)
	# Reaches the roof before the song's main tune, when the name lands.
	var climb_time: float = _music.song.get_intro_seconds() - climb_delay - roof_pause
	_opening = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_opening.tween_interval(climb_delay)
	_opening.tween_method(_set_climb, climb_height, 0.0, maxf(climb_time, 0.1)) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## Whole pixels only, so the pixel art doesn't shimmer as it scrolls.
func _set_climb(below_roof: float) -> void:
	_camera.position.y = roundf(below_roof)


## The name lands with one soft flash and a shake, and the menu follows.
func _show_name() -> void:
	_opening.kill()
	_set_climb(0.0)
	_opening = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_opening.tween_interval(menu_delay)
	_opening.tween_callback(_end_opening)
	_name.show()
	_camera.add_trauma(name_shake)
	_flash.show()
	var fade := create_tween()
	fade.tween_property(_flash, "modulate:a", 0.0, 0.5).from(0.6)
	fade.tween_callback(_flash.hide)


func _skip_opening() -> void:
	if not is_opening():
		return
	_opening.kill()
	_music.skip_intro()
	_end_opening()


func _end_opening() -> void:
	_opening = null
	_set_climb(0.0)
	_name.show()
	_menu.show()
	_hint.show()


func _on_chosen(index: int) -> void:
	match _menu.options[index]:
		"START":
			start_requested.emit()
		"NEW GAME":
			_show_menu(false)
			_new_game.open(_menu.input)
		"OPTIONS":
			_show_menu(false)
			_options.open(_menu.input)
		"QUIT":
			quit_requested.emit()


## The options and the NEW GAME question take the menu's place.
func _show_menu(is_shown: bool) -> void:
	_menu.visible = is_shown
	_hint.visible = is_shown
