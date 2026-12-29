class_name TestContext
extends RefCounted
## Helpers for headless tests: checks, loading rooms, and faking input.
##
## Always wait with physics_frames(), not process frames: headless Godot runs
## process frames uncapped, so they say nothing about game time.

var tree: SceneTree
var current_test: String = ""
var checks: int = 0
var failures: int = 0

var _room: Node = null
var _held_keys: Array[Key] = []


func _init(scene_tree: SceneTree) -> void:
	tree = scene_tree
	# Files per run, so tests never touch the player's own progress and
	# settings and runs side by side don't share them.
	Progress.path = "user://test_progress_%d.json" % OS.get_process_id()
	VolumeSettings.path = "user://test_settings_%d.json" % OS.get_process_id()


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("     %s: %s" % [current_test, message])


## Loads a level as the test's room.
func load_room(path: String = "res://scenes/levels/test_room.tscn") -> Node:
	return add_room(load(path).instantiate())


## Loads the whole game, straight to the title's menu. The opening is tested
## on its own, in test_title_opening.gd.
##
## Main isn't named here: this script loads before the autoloads its code needs.
func load_game() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set(&"play_opening", false)
	return add_room(main)


## Adds a scene the test has already set up as its room. Adding a second one
## in the same test frees the first, so it can't keep reacting to input in
## later tests.
func add_room(room: Node) -> Node:
	if is_instance_valid(_room):
		tree.root.remove_child(_room)
		_room.queue_free()
	_room = room
	tree.root.add_child(_room)
	return _room


func physics_frames(count: int) -> void:
	for i in count:
		await tree.physics_frame


func press_key(key: Key) -> void:
	_send_key(key, true)
	_held_keys.append(key)


func release_key(key: Key) -> void:
	_send_key(key, false)
	_held_keys.erase(key)


## Presses a key, holds it for hold_frames physics frames, then releases it.
func tap_key(key: Key, hold_frames: int = 2) -> void:
	press_key(key)
	await physics_frames(hold_frames)
	release_key(key)


func joy_button(device: int, button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	_send(event)


func joy_axis(device: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	_send(event)


## Called by the runner after each test: releases input, frees the room,
## deletes saved progress and settings, and removes any extra player bindings the test created.
func reset() -> void:
	for key: Key in _held_keys.duplicate():
		release_key(key)
	for player_index: int in range(1, 3):
		InputBindings.clear(player_index)
	if is_instance_valid(_room):
		_room.queue_free()
	_room = null
	for path: String in [Progress.path, VolumeSettings.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	VolumeSettings.load_saved()  # No file: back to full volume.
	# A hit-stop still running must not slow down the next test, and a room
	# transition cut short must not leave the game paused.
	Engine.time_scale = 1.0
	tree.paused = false
	await physics_frames(2)


func _send_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	_send(event)


## Applies a fake input event right away. parse_input_event() only queues
## it until Godot next flushes input, which in headless runs can fall either
## side of the next physics frame, so a press sometimes landed a frame late.
func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
