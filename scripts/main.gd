class_name Main
extends Node
## The game's entry point. Shows one screen at a time as its child (the
## story, title, stage select, or a stage) and swaps them as the player starts, restarts or
## quits. Holding the current screen as a child, rather than using
## SceneTree.change_scene_to_file(), keeps the pause menu above every stage
## and lets tests load the whole game like any other scene.
##
## A stage may have a `finished` signal (e.g. after its boss); Main then
## marks it cleared, saves that (see Progress) and returns to stage select, or
## after the final stage tells the ending.

@export var title_scene: PackedScene
## Told once, before the title, when the game starts.
@export var story_scene: PackedScene
@export var stage_select_scene: PackedScene
## Told each time the final stage is finished, then the credits.
@export var ending_scene: PackedScene
@export var credits_scene: PackedScene
## Whether the game opens with the story and then the climb up the title's
## skyscraper. Quitting a stage goes straight to the menu.
@export var play_opening: bool = true
## The stages on offer, in stage select order.
@export var stages: Array[StageInfo] = []
## Rooms for trying things out, by the name that opens them on the website:
## add ?room=<name> to its address. Nothing in the game leads there.
@export var practice_rooms: Dictionary[String, PackedScene] = {}

var current: Node = null
## The stage played last, which RESTART STAGE starts again.
var stage: StageInfo = null
## Ids of the stages finished, in this game or an earlier one.
var cleared: Array[StringName] = []

@onready var _pause_menu: PauseMenu = $PauseMenu


func _ready() -> void:
	VolumeSettings.load_saved()
	cleared = Progress.load_cleared()
	_pause_menu.restart_requested.connect(func() -> void: start_stage(stage))
	_pause_menu.quit_requested.connect(show_title)
	if start_practice(_get_requested_room()):
		pass
	elif play_opening:
		show_story()
	else:
		show_title()
	# Build the stages' music while the player watches the opening.
	for info in stages:
		if info.song:
			info.song.prepare()


## The ?room= part of the web page's address, or empty.
func _get_requested_room() -> String:
	if not OS.has_feature("web"):
		return ""
	var room: Variant = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('room')", true)
	return room if room is String else ""


## Starts a practice room. False if there is none by that name.
func start_practice(room_name: String) -> bool:
	if not practice_rooms.has(room_name):
		return false
	play_opening = false  # Quitting it goes straight to the menu.
	var info := StageInfo.new()
	info.scene = practice_rooms[room_name]
	start_stage(info)
	return true


func show_story() -> void:
	var story: OpeningStory = story_scene.instantiate()
	story.finished.connect(_on_story_finished, CONNECT_DEFERRED)
	_show(story, false)


## A skipped story skips the climb too: one press gets to the menu.
func _on_story_finished(skipped: bool) -> void:
	play_opening = not skipped
	show_title()


func show_title() -> void:
	var title: TitleScreen = title_scene.instantiate()
	title.play_opening = play_opening
	title.with_hush = stages.any(func(info: StageInfo) -> bool: return info.needs_whole_heart and cleared.has(info.id))
	title.has_progress = not cleared.is_empty()
	play_opening = false
	# Deferred: the request comes from inside the screen being replaced.
	title.start_requested.connect(show_stage_select, CONNECT_DEFERRED)
	title.new_game_requested.connect(start_over, CONNECT_DEFERRED)
	title.quit_requested.connect(get_tree().quit, CONNECT_DEFERRED)
	_show(title, false)


## Forgets every cleared stage and begins as the very first time did. The
## volume is not progress, so it stays.
func start_over() -> void:
	cleared.clear()
	Progress.save_cleared(cleared)
	stage = null
	play_opening = true
	show_story()


## The stages to offer: all but the final one until the Heart is whole. Worked
## out from the cleared stages, so an older save opens it too.
func get_open_stages() -> Array[StageInfo]:
	var won: Array[int] = []
	for info in stages:
		if cleared.has(info.id):
			won.append(info.heart_piece)
	var is_whole: bool = HeartPieces.Piece.values().all(func(piece: int) -> bool: return won.has(piece))
	return stages.filter(func(info: StageInfo) -> bool: return is_whole or not info.needs_whole_heart)


## `just_cleared` is the stage finished just now, if it was the first time.
func show_stage_select(just_cleared: StringName = &"") -> void:
	var screen: StageSelect = stage_select_scene.instantiate()
	var open: Array[StageInfo] = get_open_stages()
	screen.stages = open
	screen.cleared = cleared
	screen.just_cleared = just_cleared
	screen.selected = maxi(open.find(stage), 0)
	screen.stage_chosen.connect(start_stage, CONNECT_DEFERRED)
	screen.back_requested.connect(show_title, CONNECT_DEFERRED)
	_show(screen, false)


func start_stage(info: StageInfo) -> void:
	stage = info
	var level: Node = info.scene.instantiate()
	if level.has_signal(&"finished"):
		level.connect(&"finished", _on_stage_finished, CONNECT_DEFERRED)
	_show(level, true)


func _on_stage_finished() -> void:
	if not stages.has(stage):
		show_title()  # Practice is not progress.
		return
	var is_first_time: bool = not cleared.has(stage.id)
	if is_first_time:
		cleared.append(stage.id)
		Progress.save_cleared(cleared)
	if stage.needs_whole_heart:
		show_ending()
	else:
		show_stage_select(stage.id if is_first_time else &"")


func show_ending() -> void:
	var story: EndingStory = ending_scene.instantiate()
	story.finished.connect(_on_ending_told, CONNECT_DEFERRED)
	_show(story, false)


## A skipped ending still shows the rooftop; one more press leaves it.
func _on_ending_told(_skipped: bool) -> void:
	var story: EndingStory = current
	var credits: CreditsScreen = credits_scene.instantiate()
	credits.song_from = story.get_line_start(story.lines.size())
	credits.finished.connect(show_title, CONNECT_DEFERRED)
	_show(credits, false)


func _show(screen: Node, pausable: bool) -> void:
	_pause_menu.close()
	_pause_menu.enabled = pausable
	get_tree().paused = false
	if current:
		remove_child(current)
		current.queue_free()
	current = screen
	add_child(current)
