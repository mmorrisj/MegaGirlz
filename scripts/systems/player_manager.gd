extends Node
## Autoload that owns player slots: which input device drives which player.
##
## Single player for now. Player 1 plays on the keyboard and, at the same
## time, the first connected controller; plugging a controller in or out
## rebinds it. Local co-op (extra players, drop-in/drop-out) comes later.

const MAX_PLAYERS: int = 3

## The controller driving player 1, or -1 for none.
var player_one_joypad: int = -1

var _inputs: Array[PlayerInput] = []


func _ready() -> void:
	_inputs.append(PlayerInput.new(0))
	bind_player_one(Input.get_connected_joypads())
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


## Returns the input for a player slot, or null if that slot is empty.
func get_input(player_index: int) -> PlayerInput:
	if player_index < 0 or player_index >= _inputs.size():
		return null
	return _inputs[player_index]


## Binds player 1 to the keyboard plus the first of `joypads` (device ids,
## lowest first, as Input.get_connected_joypads() lists them), if any.
func bind_player_one(joypads: Array[int]) -> void:
	InputBindings.bind_keyboard(0)
	player_one_joypad = joypads.min() if not joypads.is_empty() else -1
	if player_one_joypad >= 0:
		InputBindings.add_joypad(0, player_one_joypad)


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	bind_player_one(Input.get_connected_joypads())
