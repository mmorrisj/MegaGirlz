extends RefCounted
## The stage select screen: A/D choose a stage, Space starts it, Enter goes
## back to the title.

const SELECT: String = "res://scenes/ui/stage_select.tscn"
const MAIN: String = "res://scenes/main.tscn"


func _stage(id: StringName, title: String) -> StageInfo:
	var info := StageInfo.new()
	info.id = id
	info.title = title
	return info


## The screen on its own, with two made-up stages.
func _open(ctx: TestContext, cleared: Array[StringName] = []) -> StageSelect:
	var screen: StageSelect = load(SELECT).instantiate()
	screen.stages = [_stage(&"one", "ONE"), _stage(&"two", "TWO")]
	screen.cleared = cleared
	ctx.add_room(screen)
	await ctx.physics_frames(3)
	return screen


## The whole game, with a second stage: the test room.
func _start_game(ctx: TestContext) -> Main:
	var main: Main = load(MAIN).instantiate()
	main.play_opening = false
	var second: StageInfo = _stage(&"test_room", "TEST ROOM")
	second.scene = load("res://scenes/levels/test_room.tscn")
	main.stages = [main.stages[0], second]
	ctx.add_room(main)
	await ctx.physics_frames(3)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	return main


func test_left_and_right_choose_and_wrap(ctx: TestContext) -> void:
	var screen: StageSelect = await _open(ctx)
	ctx.check(screen.selected == 0, "It should start on the first stage")
	await ctx.tap_key(KEY_D)
	ctx.check(screen.selected == 1, "Right should move to the next stage")
	await ctx.tap_key(KEY_D)
	ctx.check(screen.selected == 0, "and wrap around at the end")
	await ctx.tap_key(KEY_A)
	ctx.check(screen.selected == 1, "Left should wrap the other way")


func test_jump_starts_the_selected_stage_on_release(ctx: TestContext) -> void:
	var screen: StageSelect = await _open(ctx)
	var chosen: Array[StringName] = []
	screen.stage_chosen.connect(func(stage: StageInfo) -> void: chosen.append(stage.id))
	await ctx.tap_key(KEY_D)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(5)
	ctx.check(chosen.is_empty(), "Holding jump should not start it yet")
	ctx.release_key(KEY_SPACE)
	await ctx.physics_frames(3)
	ctx.check(chosen == ([&"two"] as Array[StringName]), "Releasing jump should start the selected stage (%s)" % [chosen])


func test_only_cleared_stages_say_clear(ctx: TestContext) -> void:
	var screen: StageSelect = await _open(ctx, [&"two"])
	var cards: Array[Node] = screen.find_children("*", "StageCard", true, false)
	ctx.check(cards.size() == 2, "There should be a card per stage, there are %d" % cards.size())
	ctx.check(not (cards[0] as StageCard).is_cleared and (cards[1] as StageCard).is_cleared, "Only the second should be marked CLEAR")


func test_pause_goes_back_to_the_title(ctx: TestContext) -> void:
	var main: Main = await _start_game(ctx)
	ctx.check(main.current is StageSelect, "START should open stage select")
	await ctx.tap_key(KEY_ENTER)
	await ctx.physics_frames(2)
	ctx.check(main.current is TitleScreen, "Pause should go back to the title")
	ctx.check(not ctx.tree.paused, "without pausing the game")


func test_restart_reloads_the_stage_being_played(ctx: TestContext) -> void:
	var main: Main = await _start_game(ctx)
	await ctx.tap_key(KEY_D)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(20)
	ctx.check(main.current.scene_file_path.ends_with("test_room.tscn"), "It should start the second stage")
	var first: Node = main.current
	await ctx.tap_key(KEY_ENTER)
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	ctx.check(main.current != first and main.current.scene_file_path.ends_with("test_room.tscn"),
		"RESTART STAGE should reload that stage, not the first one")


func test_quitting_a_stage_does_not_clear_it(ctx: TestContext) -> void:
	var main: Main = await _start_game(ctx)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(5)
	await ctx.tap_key(KEY_ENTER)
	await ctx.tap_key(KEY_W)  # Wraps up to QUIT TO TITLE.
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	ctx.check(main.current is TitleScreen and main.cleared.is_empty(), "Quitting should not mark the stage cleared")


func test_finishing_twice_marks_it_once_and_keeps_the_cursor(ctx: TestContext) -> void:
	var main: Main = await _start_game(ctx)
	for i in 2:
		main.start_stage(main.stages[0])
		await ctx.physics_frames(3)
		main.current.emit_signal(&"finished")
		await ctx.physics_frames(3)
	ctx.check(main.cleared == ([&"magic_cliffs"] as Array[StringName]), "One mark, however often it is cleared (%s)" % [main.cleared])
	main.start_stage(main.stages[1])
	await ctx.physics_frames(3)
	main.show_stage_select()
	await ctx.physics_frames(3)
	ctx.check((main.current as StageSelect).selected == 1, "The cursor should be on the stage just played")


func test_a_cleared_stage_gives_its_piece_of_the_heart(ctx: TestContext) -> void:
	var main: Main = load(MAIN).instantiate()
	main.play_opening = false
	ctx.add_room(main)
	await ctx.physics_frames(3)
	main.show_stage_select()
	await ctx.physics_frames(2)
	ctx.check(_lit_pieces(main) == [false, false, false], "The Heart should start empty")
	for i in 3:
		main.start_stage(main.stages[i])
		await ctx.physics_frames(3)
		main.current.emit_signal(&"finished")
		await ctx.physics_frames(5)
		var heart: HeartPieces = main.current.get_node("Heart")
		var piece: PixelShape = heart.get_pieces()[main.stages[i].heart_piece]
		ctx.check(not piece.visible, "The new piece should not be in place at once")
		await ctx.physics_frames(110)
		ctx.check(piece.visible and piece.position == Vector2.ZERO, "It should fly into its place")
		ctx.check(_lit_pieces(main).count(true) == i + 1, "Each stage should add one piece (%s)" % [_lit_pieces(main)])
	ctx.check((main.current.get_node("Heart") as HeartPieces).is_whole(), "All three stages should make it whole")
	main.show_stage_select()
	await ctx.physics_frames(3)
	ctx.check(_lit_pieces(main) == [true, true, true], "Coming back, the pieces should already be in place")


func _titles(main: Main) -> Array:
	return main.get_open_stages().map(func(stage: StageInfo) -> String: return stage.title)


func test_the_final_stage_waits_for_the_whole_heart(ctx: TestContext) -> void:
	var main: Main = load(MAIN).instantiate()
	ctx.check(main.stages.back().needs_whole_heart and main.stages.filter(func(s: StageInfo) -> bool: return s.needs_whole_heart).size() == 1, "Only the last stage should be the final one")
	var ids: Array[StringName] = [&"magic_cliffs", &"sunset_harbor", &"neon_city"]
	for missing in ids:
		main.cleared = ids.filter(func(id: StringName) -> bool: return id != missing)
		ctx.check(not _titles(main).has("THE HEART") and _titles(main).size() == 3, "Without %s it should not be offered (%s)" % [missing, _titles(main)])
	main.cleared = [&"neon_city", &"some_old_stage", &"magic_cliffs", &"sunset_harbor"]
	ctx.check(_titles(main).back() == "THE HEART", "With all three pieces it should be (%s)" % [_titles(main)])
	main.free()


func test_an_older_save_with_every_piece_opens_it(ctx: TestContext) -> void:
	Progress.save_cleared([&"magic_cliffs", &"sunset_harbor", &"neon_city"])
	var main: Main = load(MAIN).instantiate()
	main.play_opening = false
	ctx.add_room(main)
	await ctx.physics_frames(3)
	main.show_stage_select()
	await ctx.physics_frames(3)
	var screen: StageSelect = main.current
	ctx.check(screen.stages.size() == 4 and screen.selected == 0, "All four should be there, the cursor on the first")
	await ctx.tap_key(KEY_A)
	ctx.check(screen.selected == 3, "Left should wrap to the final stage")
	await ctx.physics_frames(20)
	ctx.check(_is_on_screen(screen, 3), "and scroll to it")
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(5)
	ctx.check(main.current.scene_file_path.ends_with("heart_tower.tscn"), "Jump should start it")
	main.current.emit_signal(&"finished")
	await ctx.physics_frames(5)
	ctx.check(main.current is EndingStory, "Finishing it should tell the ending")
	main.show_stage_select()
	await ctx.physics_frames(5)
	ctx.check(main.cleared.has(&"heart_tower") and (main.current as StageSelect).selected == 3 and _is_on_screen(main.current, 3), "It should be marked CLEAR, with the cursor on it")


func _is_on_screen(screen: StageSelect, index: int) -> bool:
	var card: Node2D = screen.find_children("*", "StageCard", true, false)[index]
	return card.visible and card.global_position.x >= 66.0 and card.global_position.x <= 414.0


func test_every_selected_card_is_on_screen(ctx: TestContext) -> void:
	for count in [1, 3, 4, 6]:
		var screen: StageSelect = load(SELECT).instantiate()
		for i in count:
			screen.stages.append(_stage(StringName("s%d" % i), "S"))
		ctx.add_room(screen)
		await ctx.physics_frames(3)
		for i in count:
			ctx.check(screen.selected == i and _is_on_screen(screen, i), "%d stages: number %d should be on screen when selected" % [count, i + 1])
			await ctx.tap_key(KEY_D)
			await ctx.physics_frames(18)


func test_the_last_piece_reveals_the_final_stage(ctx: TestContext) -> void:
	Progress.save_cleared([&"sunset_harbor", &"neon_city"])
	var main: Main = load(MAIN).instantiate()
	main.play_opening = false
	ctx.add_room(main)
	await ctx.physics_frames(3)
	main.start_stage(main.stages[0])
	await ctx.physics_frames(3)
	main.current.emit_signal(&"finished")
	await ctx.physics_frames(5)
	var screen: StageSelect = main.current
	var card: Node2D = screen.find_children("*", "StageCard", true, false)[3]
	ctx.check(not card.visible and screen.selected == 0, "The final card should not be there yet")
	await ctx.tap_key(KEY_A)
	ctx.check(screen.selected == 2, "or be reachable (selected %d)" % screen.selected)
	await ctx.physics_frames(110)
	ctx.check((screen.get_node("Heart") as HeartPieces).is_whole(), "The piece should land")
	ctx.check(card.visible and screen.selected == 3 and _is_on_screen(screen, 3), "and the card should slide in under the cursor")
	main.show_stage_select()
	await ctx.physics_frames(3)
	ctx.check((main.current as StageSelect).selected == 0, "Next time the cursor should be on the stage just played")


func _lit_pieces(main: Main) -> Array:
	return (main.current.get_node("Heart") as HeartPieces).get_pieces().map(func(piece: PixelShape) -> bool: return piece.visible)


func test_every_stage_hides_its_own_piece(ctx: TestContext) -> void:
	var main: Main = load(MAIN).instantiate()
	var pieces: Array[int] = []
	for stage in main.stages:
		if stage.needs_whole_heart:
			ctx.check(stage.heart_piece == -1, "The final stage has no piece to give")
			continue
		pieces.append(stage.heart_piece)
		var level: Node = stage.scene.instantiate()
		var banners: Array[Node] = level.find_children("*", "ClearBanner", true, false)
		ctx.check(banners.size() == 1 and (banners[0] as ClearBanner).piece == stage.heart_piece, "%s: the clear banner should show the stage's own piece" % stage.id)
		level.free()
	pieces.sort()
	ctx.check(pieces == ([0, 1, 2] as Array[int]), "The stages should hold one piece each (%s)" % [pieces])
	main.free()


func test_every_stage_is_complete(ctx: TestContext) -> void:
	var main: Main = load(MAIN).instantiate()
	var ids: Array[StringName] = []
	for stage in main.stages:
		ctx.check(stage.scene != null and stage.picture != null and not stage.title.is_empty(), "%s needs a scene, picture and title" % stage.id)
		ctx.check(not stage.id.is_empty() and not ids.has(stage.id), "Every stage needs its own id ('%s')" % stage.id)
		for letter in stage.title:
			ctx.check(letter == " " or PixelLabel.FONT.has(letter), "%s: the pixel font has no '%s'" % [stage.title, letter])
		ids.append(stage.id)
	ctx.check(ids == ([&"magic_cliffs", &"sunset_harbor", &"neon_city", &"heart_tower"] as Array[StringName]), "All the stages should be on the list, in order (%s)" % [ids])
	main.free()
