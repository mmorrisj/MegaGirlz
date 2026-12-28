class_name PauseMenu
extends CanvasLayer
## The pause menu: pause opens it over the stage and freezes the game
## (SceneTree.paused); RESUME or pause again closes it. OPTIONS takes the
## menu's place until it closes. RESTART STAGE and QUIT TO TITLE are requests
## for Main to act on.
##
## It runs while the game is paused (process_mode ALWAYS). It won't open
## while something else has the game paused, such as a room transition.

signal restart_requested
signal quit_requested

## Main turns this on while a stage is playing.
@export var enabled: bool = false
@export var pause_sound: SfxRecipe = preload("res://assets/audio/sfx/pause.tres")

var is_open: bool = false

var _sound: SfxPlayer

@onready var _menu: PixelMenu = $Menu
@onready var _options: OptionsMenu = $OptionsMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_menu.chosen.connect(_on_chosen)
	_options.closed.connect(_menu.show)
	_sound = SfxPlayer.new()
	_sound.recipe = pause_sound
	_sound.pitch_jitter = 0.0
	add_child(_sound)
	hide()


func _physics_process(_delta: float) -> void:
	var input: PlayerInput = PlayerManager.get_input(0)
	if not enabled or input == null or not input.is_pause_just_pressed():
		return
	if _options.visible:
		return  # There, pause goes back to this menu.
	if is_open:
		resume()
	elif not get_tree().paused:
		open()


func open() -> void:
	is_open = true
	get_tree().paused = true
	_menu.selected = 0
	_menu.input = PlayerManager.get_input(0)
	show()
	_sound.play()


func resume() -> void:
	close()
	get_tree().paused = false


## Hides the menu without touching the pause (Main does that on a swap).
func close() -> void:
	is_open = false
	_menu.input = null
	hide()


func _on_chosen(index: int) -> void:
	match index:
		0:
			resume()
		1:
			close()
			restart_requested.emit()
		2:
			_menu.hide()
			_options.open(_menu.input)
		_:
			close()
			quit_requested.emit()
