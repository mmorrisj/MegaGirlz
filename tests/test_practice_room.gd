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


func test_the_sky_run_can_be_practiced_without_saving(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	ctx.check(main.start_practice("sky"), "There should be a room called sky")
	await ctx.physics_frames(30)
	var party: Party = main.current.get_node("Party")
	ctx.check(absf(party.get_active().global_position.x - 2720.0) < 10.0 and party.get_active().is_on_floor(), "She should stand in front of the run (at %s)" % party.get_active().global_position)
	main.current.emit_signal("finished")
	await ctx.physics_frames(3)
	ctx.check(main.current is TitleScreen, "Finishing should lead to the title")
	ctx.check(main.cleared.is_empty() and Progress.load_cleared().is_empty(), "and save nothing")


func test_the_cargo_belt_can_be_practiced(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	ctx.check(main.start_practice("belt"), "There should be a room called belt")
	# Long enough for any robot near the start to have hit her.
	await ctx.physics_frames(600)
	var room: CargoRoom = main.current.get_node("CargoRoom1")
	var sister: Sister = (main.current.get_node("Party") as Party).get_active()
	ctx.check(absf(sister.global_position.x - 2136.0) < 10.0 and sister.is_on_floor(), "She should stand on the hall's first ledge (at %s)" % sister.global_position)
	ctx.check(sister.get_health().health == sister.get_health().max_health, "Nothing should hurt her while she waits there")
	ctx.check((room.get_node("RepairPost") as RepairPost).is_lit(), "She should come back there too")


func test_the_rooms_for_two_can_be_practiced(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	ctx.check(main.start_practice("pairs"), "There should be a room called pairs")
	await ctx.physics_frames(300)
	var party: Party = main.current.get_node("Party")
	var hush: Sister = party.get_active()
	ctx.check(hush.name == &"Hush" and absf(hush.global_position.x - 2456.0) < 10.0 and hush.is_on_floor(), "Hush should stand in front of the fan (at %s)" % hush.global_position)
	ctx.check((main.current.get_node("RepairPostFan") as RepairPost).is_lit(), "She should come back there too")


func test_the_searchlights_can_be_practiced(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	ctx.check(main.start_practice("lights"), "There should be a room called lights")
	# Long enough for every lamp to have swept past.
	await ctx.physics_frames(400)
	var hush: Sister = (main.current.get_node("Party") as Party).get_active()
	ctx.check(hush.name == &"Hush" and absf(hush.global_position.x - 3880.0) < 4.0 and hush.is_on_floor(), "Hush should stand unseen at the first yard's start (at %s)" % hush.global_position)
	ctx.check((main.current.get_node("RepairPostYard1") as RepairPost).is_lit(), "She should come back there too")


func test_the_night_watch_can_be_practiced(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	ctx.check(main.start_practice("watch"), "There should be a room called watch")
	await ctx.physics_frames(60)
	var hush: Sister = (main.current.get_node("Party") as Party).get_active()
	ctx.check(hush.name == &"Hush" and absf(hush.global_position.x - 5380.0) < 4.0 and hush.is_on_floor(), "Hush should stand in front of the boss's hall (at %s)" % hush.global_position)
	ctx.check((main.current.get_node("RepairPostWatch") as RepairPost).is_lit(), "She should come back there too")


func test_any_other_name_is_ignored(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	var before: Node = main.current
	for room_name in ["", "Hush", "nope", "res://scenes/levels/heart_tower.tscn"]:
		ctx.check(not main.start_practice(room_name), "'%s' should open nothing" % room_name)
	ctx.check(main.current == before, "The game should carry on as it was")
