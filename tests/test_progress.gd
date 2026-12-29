extends RefCounted
## Cleared stages are remembered after the game closes. The runner points
## Progress at a file of its own and deletes it after every test.

const MAIN: String = "res://scenes/main.tscn"


func _write(text: String) -> void:
	var file: FileAccess = FileAccess.open(Progress.path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_tests_never_touch_the_players_progress(ctx: TestContext) -> void:
	ctx.check(Progress.path != "user://progress.json", "Tests should use their own file")
	ctx.check(not FileAccess.file_exists(Progress.path), "and start each test without one")


func test_what_is_saved_comes_back(ctx: TestContext) -> void:
	ctx.check(Progress.load_cleared().is_empty(), "No file should mean no progress")
	var ids: Array[StringName] = [&"sunset_harbor", &"a_stage_from_later"]
	ctx.check(Progress.save_cleared([&"magic_cliffs"]) == OK and Progress.save_cleared(ids) == OK, "Saving should work, also over an older file")
	ctx.check(Progress.load_cleared() == ids, "The last save should come back, unknown stages too (%s)" % [Progress.load_cleared()])
	ctx.check(not FileAccess.file_exists(Progress.path + ".tmp"), "without leaving a second file behind")


func test_a_damaged_file_counts_as_no_progress(ctx: TestContext) -> void:
	for text in ["", "{\"cleared\": [\"magic", "[1, 2]", "{}", "{\"cleared\": 3}", "{\"cleared\": [7, null]}"]:
		_write(text)
		ctx.check(Progress.load_cleared().is_empty(), "'%s' should load as nothing" % text)
	Progress.save_cleared([&"magic_cliffs"])
	ctx.check(Progress.load_cleared() == ([&"magic_cliffs"] as Array[StringName]), "The next save should repair it")


func test_a_failed_save_is_reported_not_fatal(ctx: TestContext) -> void:
	var usual: String = Progress.path
	Progress.path = "user://no_such_folder/progress.json"
	var error: Error = Progress.save_cleared([&"magic_cliffs"])
	Progress.path = usual
	ctx.check(error != OK, "It should return the error")


func test_a_cleared_stage_is_still_clear_in_the_next_game(ctx: TestContext) -> void:
	var main: Main = ctx.load_room(MAIN)
	await ctx.physics_frames(3)
	main.start_stage(main.stages[1])
	await ctx.physics_frames(3)
	main.current.emit_signal(&"finished")
	await ctx.physics_frames(3)
	var next_game: Main = ctx.load_room(MAIN)
	await ctx.physics_frames(3)
	next_game.show_stage_select()
	await ctx.physics_frames(3)
	var marks: Array[bool] = []
	for card: StageCard in next_game.current.find_children("*", "StageCard", true, false):
		marks.append(card.is_cleared)
	ctx.check(marks == ([false, true, false] as Array[bool]), "Only Sunset Harbor should be marked CLEAR (%s)" % [marks])
