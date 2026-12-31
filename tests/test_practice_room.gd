extends RefCounted
## Practice rooms, which the website opens with ?room=<name>.


func test_a_known_name_starts_its_room(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	ctx.check(main.start_practice("hush"), "There should be a room called hush")
	await ctx.physics_frames(5)
	ctx.check(main.current.scene_file_path.ends_with("hush_room.tscn"), "It should be on screen")
	var first: Node = main.current
	await ctx.tap_key(KEY_ENTER)
	var pause: PauseMenu = main.get_node("PauseMenu")
	ctx.check(pause.is_open, "It should pause like a stage")
	pause.restart_requested.emit()
	await ctx.physics_frames(5)
	ctx.check(main.current != first and main.current.scene_file_path.ends_with("hush_room.tscn"), "RESTART should start it again")
	pause.quit_requested.emit()
	await ctx.physics_frames(3)
	ctx.check(main.current is TitleScreen, "QUIT should go to the title")
	ctx.check(main.cleared.is_empty(), "Practice should not count as progress")


func test_any_other_name_is_ignored(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	var before: Node = main.current
	for room_name in ["", "Hush", "nope", "res://scenes/levels/heart_tower.tscn"]:
		ctx.check(not main.start_practice(room_name), "'%s' should open nothing" % room_name)
	ctx.check(main.current == before, "The game should carry on as it was")
