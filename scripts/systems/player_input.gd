class_name PlayerInput
extends RefCounted
## Gameplay input for one player slot.
##
## A character holds a reference to one of these instead of reading Input
## directly. Swapping sisters hands the reference to another sister; the
## character scenes never change.

var player_index: int

var _move_left: StringName
var _move_right: StringName
var _jump: StringName
var _attack: StringName
var _swap_next: StringName
var _swap_prev: StringName
var _ability: StringName
var _gadget: StringName
var _move_up: StringName
var _move_down: StringName
var _pause: StringName


func _init(index: int) -> void:
	player_index = index
	_move_left = InputBindings.action_name(index, InputBindings.MOVE_LEFT)
	_move_right = InputBindings.action_name(index, InputBindings.MOVE_RIGHT)
	_jump = InputBindings.action_name(index, InputBindings.JUMP)
	_attack = InputBindings.action_name(index, InputBindings.ATTACK)
	_swap_next = InputBindings.action_name(index, InputBindings.SWAP_NEXT)
	_swap_prev = InputBindings.action_name(index, InputBindings.SWAP_PREV)
	_ability = InputBindings.action_name(index, InputBindings.ABILITY)
	_gadget = InputBindings.action_name(index, InputBindings.GADGET)
	_move_up = InputBindings.action_name(index, InputBindings.MOVE_UP)
	_move_down = InputBindings.action_name(index, InputBindings.MOVE_DOWN)
	_pause = InputBindings.action_name(index, InputBindings.PAUSE)


## -1.0 (left) to 1.0 (right).
func get_move_axis() -> float:
	return Input.get_axis(_move_left, _move_right)


func is_left_just_pressed() -> bool:
	return Input.is_action_just_pressed(_move_left)


func is_right_just_pressed() -> bool:
	return Input.is_action_just_pressed(_move_right)


func is_jump_held() -> bool:
	return Input.is_action_pressed(_jump)


func is_jump_just_pressed() -> bool:
	return Input.is_action_just_pressed(_jump)


func is_attack_just_pressed() -> bool:
	return Input.is_action_just_pressed(_attack)


func is_swap_next_just_pressed() -> bool:
	return Input.is_action_just_pressed(_swap_next)


func is_swap_prev_just_pressed() -> bool:
	return Input.is_action_just_pressed(_swap_prev)


func is_ability_just_pressed() -> bool:
	return Input.is_action_just_pressed(_ability)


func is_ability_held() -> bool:
	return Input.is_action_pressed(_ability)


func is_gadget_just_pressed() -> bool:
	return Input.is_action_just_pressed(_gadget)


func is_up_held() -> bool:
	return Input.is_action_pressed(_move_up)


func is_up_just_pressed() -> bool:
	return Input.is_action_just_pressed(_move_up)


func is_down_just_pressed() -> bool:
	return Input.is_action_just_pressed(_move_down)


func is_pause_just_pressed() -> bool:
	return Input.is_action_just_pressed(_pause)


## Any of this player's buttons except the directions, e.g. to skip a scene.
func is_any_just_pressed() -> bool:
	return is_jump_just_pressed() or is_attack_just_pressed() or is_ability_just_pressed() \
			or is_gadget_just_pressed() or is_swap_next_just_pressed() or is_swap_prev_just_pressed() or is_pause_just_pressed()
