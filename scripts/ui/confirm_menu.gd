class_name ConfirmMenu
extends Node2D
## Asks before something that can't be undone. NO is chosen first, and NO or
## pause goes back. Whoever opens it hides their own menu while it is open.

signal confirmed
signal closed

@onready var _menu: PixelMenu = $Menu


func _ready() -> void:
	_menu.chosen.connect(_on_chosen)
	hide()


func _physics_process(_delta: float) -> void:
	if visible and _menu.input and _menu.input.is_pause_just_pressed():
		close()


func open(input: PlayerInput) -> void:
	_menu.selected = 0
	_menu.input = input
	show()


func close() -> void:
	_menu.input = null
	hide()
	closed.emit()


func _on_chosen(index: int) -> void:
	if index == 0:
		close()
		return
	_menu.input = null
	confirmed.emit()
