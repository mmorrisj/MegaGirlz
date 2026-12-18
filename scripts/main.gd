class_name Main
extends Node
## The game's entry point. Shows one screen at a time as its child (the
## title, or a stage) and swaps them as the player starts, restarts or
## quits. Holding the current screen as a child, rather than using
## SceneTree.change_scene_to_file(), keeps the pause menu above every stage
## and lets tests load the whole game like any other scene.
##
## A stage may have a `finished` signal (e.g. after its boss); Main then
## returns to the title.

@export var title_scene: PackedScene
@export var stage_scene: PackedScene

var current: Node = null

@onready var _pause_menu: PauseMenu = $PauseMenu


func _ready() -> void:
	_pause_menu.restart_requested.connect(start_stage)
	_pause_menu.quit_requested.connect(show_title)
	show_title()


func show_title() -> void:
	var title: TitleScreen = title_scene.instantiate()
	# Deferred: the request comes from inside the screen being replaced.
	title.start_requested.connect(start_stage, CONNECT_DEFERRED)
	title.quit_requested.connect(get_tree().quit, CONNECT_DEFERRED)
	_show(title, false)


func start_stage() -> void:
	var stage: Node = stage_scene.instantiate()
	if stage.has_signal(&"finished"):
		stage.connect(&"finished", show_title, CONNECT_DEFERRED)
	_show(stage, true)


func _show(screen: Node, pausable: bool) -> void:
	_pause_menu.close()
	_pause_menu.enabled = pausable
	get_tree().paused = false
	if current:
		remove_child(current)
		current.queue_free()
	current = screen
	add_child(current)
