extends RefCounted
## The game loop: title screen, stage select, pause menu, and back to stage
## select after the stage. Loads the whole game (scenes/main.tscn) and plays it with keys:
## Space chooses, W/S move the cursor, Enter pauses.

const MAIN: String = "res://scenes/main.tscn"


func _start_game(ctx: TestContext) -> Main:
	var main: Main = ctx.load_room(MAIN)
	await ctx.physics_frames(3)
	return main


func _start_stage(ctx: TestContext) -> Main:
	var main: Main = await _start_game(ctx)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(20)
	return main


func test_title_leads_to_stage_select_then_the_stage(ctx: TestContext) -> void:
	var main: Main = await _start_game(ctx)
	ctx.check(main.current is TitleScreen, "The game should open on the title")
	var menu: PixelMenu = main.current.get_node("Menu")
	await ctx.tap_key(KEY_S)
	ctx.check(menu.selected == 1, "Down should move to QUIT")
	await ctx.tap_key(KEY_W)
	ctx.check(menu.selected == 0, "Up should move back to START")
	await ctx.tap_key(KEY_W)
	ctx.check(menu.selected == 1, "The cursor should wrap around")
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(2)
	ctx.check(main.current is StageSelect, "START should open stage select")
	ctx.check(not ctx.tree.root.find_children("*", "TitleScreen", true, false).size(), "The title should be gone")
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(2)
	ctx.check(main.current.has_node("Party"), "Choosing a stage should load it")
	await ctx.physics_frames(15)
	ctx.check((main.current.get_node("Gigi") as Sister).is_on_floor(), "Choosing should not make her jump")


func test_pause_freezes_and_resume_continues(ctx: TestContext) -> void:
	var main: Main = await _start_stage(ctx)
	var gigi: Sister = main.current.get_node("Gigi")
	var pause: PauseMenu = main.get_node("PauseMenu")
	await ctx.tap_key(KEY_ENTER)
	ctx.check(ctx.tree.paused and pause.is_open and pause.visible, "Enter should pause and open the menu")
	var x: float = gigi.global_position.x
	ctx.press_key(KEY_D)
	await ctx.physics_frames(10)
	ctx.release_key(KEY_D)
	ctx.check(gigi.global_position.x == x, "Nothing should move while paused")
	# RESUME with jump: she must not jump on the same press.
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	ctx.check(not ctx.tree.paused and not pause.visible, "RESUME should unpause")
	ctx.check(gigi.is_on_floor(), "Choosing RESUME should not make her jump")
	# Pause again, then pause once more to close.
	await ctx.tap_key(KEY_ENTER)
	await ctx.tap_key(KEY_ENTER)
	ctx.check(not ctx.tree.paused and not pause.is_open, "Pressing pause again should resume")


func test_restart_and_quit_to_title(ctx: TestContext) -> void:
	var main: Main = await _start_stage(ctx)
	var first_stage: Node = main.current
	await ctx.tap_key(KEY_ENTER)
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(2)
	ctx.check(main.current != first_stage and main.current.has_node("Party"), "RESTART STAGE should load a fresh stage")
	ctx.check(not is_instance_valid(first_stage), "The old stage should be freed")
	ctx.check(not ctx.tree.paused, "The restarted stage should not be paused")
	await ctx.tap_key(KEY_ENTER)
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(2)
	ctx.check(main.current is TitleScreen, "QUIT TO TITLE should show the title")
	ctx.check(not ctx.tree.paused, "The title should not be paused")
	await ctx.tap_key(KEY_ENTER)
	ctx.check(not ctx.tree.paused, "Pause should do nothing on the title")


func test_no_pause_during_a_room_transition(ctx: TestContext) -> void:
	var main: Main = await _start_stage(ctx)
	var gigi: Sister = main.current.get_node("Gigi")
	var pause: PauseMenu = main.get_node("PauseMenu")
	gigi.global_position = Vector2(1100, 90)
	gigi.get_hurtbox().make_invulnerable(100.0)
	await ctx.physics_frames(10)
	ctx.press_key(KEY_D)
	for i in 120:
		await ctx.physics_frames(1)
		if ctx.tree.paused:
			break
	ctx.release_key(KEY_D)
	ctx.check(ctx.tree.paused, "The door transition should have started")
	await ctx.tap_key(KEY_ENTER)
	ctx.check(not pause.is_open, "Pause should not open during a transition")


func test_clearing_the_stage_returns_to_stage_select(ctx: TestContext) -> void:
	var main: Main = await _start_stage(ctx)
	var stage: Node = main.current
	stage.finish_delay = 0.2
	var boss: GuardianBot = stage.get_node("GuardianBot")
	stage.get_node("Gigi").global_position = Vector2(1150, 90)
	await ctx.physics_frames(10)
	await ctx.tap_key(KEY_D, 25)
	boss.get_health().take_damage(boss.get_health().max_health)
	for i in 120:
		await ctx.physics_frames(1)
		if main.current is StageSelect:
			break
	ctx.check(main.current is StageSelect, "After Stage clear the game should return to stage select")
	ctx.check(main.cleared.has(&"magic_cliffs"), "with Magic Cliffs marked CLEAR")
