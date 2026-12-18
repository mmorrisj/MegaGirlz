class_name TitleScreen
extends Node2D
## The title: the game's name, a stripe for each sister in her color, and a
## START / QUIT menu for player 1.

signal start_requested
signal quit_requested

@onready var _menu: PixelMenu = $Menu


func _ready() -> void:
	_menu.input = PlayerManager.get_input(0)
	_menu.chosen.connect(_on_chosen)


func _on_chosen(index: int) -> void:
	if index == 0:
		start_requested.emit()
	else:
		quit_requested.emit()
