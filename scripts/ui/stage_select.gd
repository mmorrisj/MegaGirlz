class_name StageSelect
extends Node2D
## Choosing a stage: a row of cards, one per stage. Left and right move,
## jump starts the stage, pause goes back to the title. It only emits
## signals; Main swaps the screens.
##
## Three cards fit; with more, the row scrolls and the next card peeks in at
## the edge. Below the cards is the Heart, with the pieces won back so far.
## Winning the last piece makes the final stage's card appear.

signal stage_chosen(stage: StageInfo)
signal back_requested

const CARDS_ON_SCREEN: int = 3

## Pixels from the middle of one card to the next.
@export var card_spacing: float = 150.0
## How far the row leans to let the next card, off screen, peek in.
@export var peek: float = 12.0
@export var scroll_time: float = 0.2
@export var move_sound: SfxRecipe = preload("res://assets/audio/sfx/menu_move.tres")
@export var choose_sound: SfxRecipe = preload("res://assets/audio/sfx/menu_choose.tres")
@export var piece_sound: SfxRecipe = preload("res://assets/audio/sfx/pickup.tres")

## Set these before adding the screen to the tree.
var stages: Array[StageInfo] = []
## Ids of the stages to mark CLEAR.
var cleared: Array[StringName] = []
## The stage cleared just now for the first time, if any: its piece flies
## from its card into the Heart.
var just_cleared: StringName = &""
## Which stage the cursor is on. Wraps around at both ends.
var selected: int = 0:
	set(value):
		selected = posmod(value, maxi(_get_card_count(), 1))
		_refresh()

## Jump is down on a stage. It starts on release, like PixelMenu, so she
## doesn't jump on arrival.
var _confirming: bool = false
## True until the last piece of the Heart lands: the final stage's card, the
## last one, isn't there yet.
var _is_final_hidden: bool = false
var _scroll: Tween
var _cards: Array[StageCard] = []
var _move_player: SfxPlayer
var _choose_player: SfxPlayer
var _piece_player: SfxPlayer

@onready var _row: Node2D = $Cards
## Where the middle of the visible cards goes.
@onready var _row_middle: float = _row.position.x
@onready var _heart: HeartPieces = $Heart


func _ready() -> void:
	for i in stages.size():
		var card := StageCard.new()
		card.stage = stages[i]
		card.is_cleared = cleared.has(stages[i].id)
		card.position.x = i * card_spacing
		_row.add_child(card)
		_cards.append(card)
	_move_player = _add_sound(move_sound)
	_choose_player = _add_sound(choose_sound)
	_piece_player = _add_sound(piece_sound)
	_is_final_hidden = _is_last_piece_new()
	if _is_final_hidden:
		_cards.back().hide()
	_refresh()
	_row.position.x = _get_row_x()
	_show_heart()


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


func _show_heart() -> void:
	var won: Array[int] = []
	for stage in stages:
		if stage.heart_piece >= 0 and cleared.has(stage.id):
			won.append(stage.heart_piece)
	_heart.show_pieces(won)
	if _heart.is_whole():
		_heart.beat(1.6)
	for i in stages.size():
		if stages[i].id == just_cleared and won.has(stages[i].heart_piece):
			_heart.landed.connect(_piece_player.play)
			_heart.fly_in(stages[i].heart_piece, _cards[i].global_position - _heart.global_position, 0.5, 0.9)
	if _is_final_hidden:
		_heart.landed.connect(_reveal_final)


## Did the stage cleared just now win the last piece, with a final stage to open?
func _is_last_piece_new() -> bool:
	return not stages.is_empty() and stages.back().needs_whole_heart \
			and stages.any(func(stage: StageInfo) -> bool: return stage.id == just_cleared and stage.heart_piece >= 0)


## The final stage's card slides in, under the cursor.
func _reveal_final() -> void:
	_is_final_hidden = false
	_cards.back().show()
	selected = stages.size() - 1
	_scroll_row()


func _get_card_count() -> int:
	return stages.size() - int(_is_final_hidden)


## Where the row has to be for the selected card to be on screen.
func _get_row_x() -> float:
	var count: int = _get_card_count()
	if count <= CARDS_ON_SCREEN:
		return roundf(_row_middle - (count - 1) / 2.0 * card_spacing)
	var first: int = clampi(selected - 1, 0, count - CARDS_ON_SCREEN)
	var x: float = _row_middle - (first + 1) * card_spacing
	if first > 0:
		x += peek
	if first < count - CARDS_ON_SCREEN:
		x -= peek
	return x


func _scroll_row() -> void:
	if _scroll:
		_scroll.kill()
	_scroll = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_scroll.tween_property(_row, "position:x", _get_row_x(), scroll_time) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _move(step: int) -> void:
	selected += step
	_move_player.play()
	_scroll_row()


func _refresh() -> void:
	for i in _cards.size():
		_cards[i].is_selected = i == selected


func _add_sound(recipe: SfxRecipe) -> SfxPlayer:
	var player := SfxPlayer.new()
	player.recipe = recipe
	player.pitch_jitter = 0.0
	add_child(player)
	return player
