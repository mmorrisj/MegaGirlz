class_name StageSelect
extends Node2D
## Choosing a stage: a row of cards, one per stage. Left and right move,
## jump starts the stage, pause goes back to the title. It only emits
## signals; Main swaps the screens.

signal stage_chosen(stage: StageInfo)
signal back_requested

## Pixels from the middle of one card to the next. Three fit on screen.
@export var card_spacing: float = 150.0
@export var move_sound: SfxRecipe = preload("res://assets/audio/sfx/menu_move.tres")
@export var choose_sound: SfxRecipe = preload("res://assets/audio/sfx/menu_choose.tres")

## Set these before adding the screen to the tree.
var stages: Array[StageInfo] = []
## Ids of the stages to mark CLEAR.
var cleared: Array[StringName] = []
## Which stage the cursor is on. Wraps around at both ends.
var selected: int = 0:
	set(value):
		selected = posmod(value, maxi(stages.size(), 1))
		_refresh()

## Jump is down on a stage. It starts on release, like PixelMenu, so she
## doesn't jump on arrival.
var _confirming: bool = false
var _cards: Array[StageCard] = []
var _move_player: SfxPlayer
var _choose_player: SfxPlayer

@onready var _row: Node2D = $Cards


func _ready() -> void:
	for i in stages.size():
		var card := StageCard.new()
		card.stage = stages[i]
		card.is_cleared = cleared.has(stages[i].id)
		card.position.x = roundf((i - (stages.size() - 1) / 2.0) * card_spacing)
		_row.add_child(card)
		_cards.append(card)
	_move_player = _add_sound(move_sound)
	_choose_player = _add_sound(choose_sound)
	_refresh()


func _physics_process(_delta: float) -> void:
	var input: PlayerInput = PlayerManager.get_input(0)
	if input == null or stages.is_empty():
		return
	if _confirming:
		if not input.is_jump_held():
			_confirming = false
			_choose_player.play()
			stage_chosen.emit(stages[selected])
	elif input.is_pause_just_pressed():
		back_requested.emit()
	elif input.is_left_just_pressed():
		_move(-1)
	elif input.is_right_just_pressed():
		_move(1)
	elif input.is_jump_just_pressed():
		_confirming = true


func _move(step: int) -> void:
	selected += step
	_move_player.play()


func _refresh() -> void:
	for i in _cards.size():
		_cards[i].is_selected = i == selected


func _add_sound(recipe: SfxRecipe) -> SfxPlayer:
	var player := SfxPlayer.new()
	player.recipe = recipe
	player.pitch_jitter = 0.0
	add_child(player)
	return player
