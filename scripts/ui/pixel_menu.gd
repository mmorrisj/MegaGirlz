class_name PixelMenu
extends Node2D
## A vertical list of options in the pixel font, centered on the node. Up
## and down move the cursor (wrapping around), jump chooses. It reads one
## player's input, set by whoever opens it; with no input it ignores keys.
##
## The choice happens when jump is released, not pressed: choosing RESUME
## or START hands control back to the game, and a jump still held down
## there would make the sister jump on the spot.

signal chosen(index: int)

@export var options: PackedStringArray = []
@export var color: Color = Color(0.75, 0.78, 0.85)
## Above 1.0 so the selected option glows with HDR glow.
@export var selected_color: Color = Color(2.2, 1.7, 0.8)
@export_range(1, 8) var pixel_scale: int = 1
## Font pixels from one option to the next.
@export var line_spacing: int = 12
@export var move_sound: SfxRecipe = preload("res://assets/audio/sfx/menu_move.tres")
@export var choose_sound: SfxRecipe = preload("res://assets/audio/sfx/menu_choose.tres")

var selected: int = 0:
	set(value):
		selected = posmod(value, maxi(options.size(), 1))
		_refresh()
var input: PlayerInput = null

var _confirming: bool = false
var _labels: Array[PixelLabel] = []
var _cursor: PixelLabel
var _move_player: SfxPlayer
var _choose_player: SfxPlayer


func _ready() -> void:
	for i in options.size():
		var label := PixelLabel.new()
		label.text = options[i]
		label.pixel_scale = pixel_scale
		label.position = Vector2(0, i * line_spacing * pixel_scale)
		add_child(label)
		_labels.append(label)
	_cursor = PixelLabel.new()
	_cursor.text = ">"
	_cursor.pixel_scale = pixel_scale
	_cursor.color = selected_color
	add_child(_cursor)
	_move_player = _sound(move_sound)
	_choose_player = _sound(choose_sound)
	_refresh()


## Reads input on physics ticks, like gameplay, so a press is never missed
## when several ticks run between two rendered frames.
func _physics_process(_delta: float) -> void:
	if input == null or not is_visible_in_tree() or options.is_empty():
		_confirming = false
		return
	if _confirming:
		if not input.is_jump_held():
			_confirming = false
			choose()
	elif input.is_up_just_pressed():
		move(-1)
	elif input.is_down_just_pressed():
		move(1)
	elif input.is_jump_just_pressed():
		_confirming = true


func move(step: int) -> void:
	selected += step
	_move_player.play()


func choose() -> void:
	_choose_player.play()
	chosen.emit(selected)


func _refresh() -> void:
	if _labels.is_empty():
		return
	for i in _labels.size():
		_labels[i].color = selected_color if i == selected else color
	var label: PixelLabel = _labels[selected]
	var gap: float = 8.0 * pixel_scale
	_cursor.position = label.position - Vector2(label.get_text_size().x / 2.0 + gap, 0.0)


func _sound(recipe: SfxRecipe) -> SfxPlayer:
	var player := SfxPlayer.new()
	player.recipe = recipe
	player.pitch_jitter = 0.0
	add_child(player)
	return player
