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
	for i in main.stages.size():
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


func _lit_pieces(main: Main) -> Array:
	return (main.current.get_node("Heart") as HeartPieces).get_pieces().map(func(piece: PixelShape) -> bool: return piece.visible)


func test_every_stage_hides_its_own_piece(ctx: TestContext) -> void:
	var main: Main = load(MAIN).instantiate()
	var pieces: Array[int] = []
	for stage in main.stages:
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
	ctx.check(ids == ([&"magic_cliffs", &"sunset_harbor", &"neon_city"] as Array[StringName]), "All three stages should be on the list, in order (%s)" % [ids])
	main.free()
