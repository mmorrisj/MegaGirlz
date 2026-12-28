class_name OptionsMenu
extends Node2D
## Music and sound volume. Up and down choose a row, left and right change
## it, BACK or pause closes it. The title and the pause menu each have one;
## they hide their own menu while it is open. Changes are heard and saved
## right away.

signal closed

## The bus each row changes, in the menu's order; the rows after are BACK.
const BUSES: Array[StringName] = [VolumeSettings.MUSIC, VolumeSettings.SFX]

@onready var _menu: PixelMenu = $Menu
@onready var _bars: Array[LevelBar] = [$MusicBar, $SoundBar]
@onready var _change_sound: SfxPlayer = $ChangeSound


func _ready() -> void:
	_menu.chosen.connect(_on_chosen)
	hide()


func _physics_process(_delta: float) -> void:
	if not visible or _menu.input == null:
		return
	if _menu.input.is_pause_just_pressed():
		close()
	elif _menu.input.is_left_just_pressed():
		_change(-1)
	elif _menu.input.is_right_just_pressed():
		_change(1)
	_refresh()


func open(input: PlayerInput) -> void:
	_menu.selected = 0
	_menu.input = input
	_refresh()
	show()


func close() -> void:
	_menu.input = null
	hide()
	closed.emit()


func _change(step: int) -> void:
	if _menu.selected >= BUSES.size():
		return
	var bus: StringName = BUSES[_menu.selected]
	VolumeSettings.set_level(bus, VolumeSettings.get_level(bus) + step)
	VolumeSettings.save()
	# At the new volume, so the sound row can be set by ear.
	_change_sound.play()


func _refresh() -> void:
	for i in BUSES.size():
		_bars[i].level = VolumeSettings.get_level(BUSES[i])
		_bars[i].color = _menu.selected_color if i == _menu.selected else _menu.color


func _on_chosen(index: int) -> void:
	if index >= BUSES.size():
		close()
