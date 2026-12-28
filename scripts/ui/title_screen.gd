class_name TitleScreen
extends Node2D
## The title: the game's name, a stripe for each sister in her color, and a
## START / OPTIONS / QUIT menu for player 1.

signal start_requested
signal quit_requested

@onready var _menu: PixelMenu = $Menu
@onready var _hint: PixelLabel = $Hint
@onready var _options: OptionsMenu = $OptionsMenu


func _ready() -> void:
	_menu.input = PlayerManager.get_input(0)
	_menu.chosen.connect(_on_chosen)
	_options.closed.connect(_show_options.bind(false))


func _on_chosen(index: int) -> void:
	match index:
		0:
			start_requested.emit()
		1:
			_show_options(true)
		_:
			quit_requested.emit()


## Swaps between the menu and the options, which take the same place.
func _show_options(is_open: bool) -> void:
	_menu.visible = not is_open
	_hint.visible = not is_open
	if is_open:
		_options.open(_menu.input)
