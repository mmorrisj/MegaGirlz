extends RefCounted
## NEW GAME on the title: clears the saved stages, after asking. Played with
## keys: Space chooses, W/S move the cursor, Enter goes back.

const ALL: Array[StringName] = [&"magic_cliffs", &"sunset_harbor", &"neon_city", &"heart_tower"]


func _open(ctx: TestContext, saved: Array[StringName]) -> Main:
	if not saved.is_empty():
		Progress.save_cleared(saved)
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	return main


func _choose_new_game(ctx: TestContext, main: Main) -> ConfirmMenu:
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(2)
	return main.current.get_node("NewGameMenu")


func test_it_is_only_there_with_something_to_clear(ctx: TestContext) -> void:
	var main: Main = await _open(ctx, [])
	var menu: PixelMenu = main.current.get_node("Menu")
	ctx.check(menu.options == PackedStringArray(["START", "OPTIONS", "QUIT"]), "A first game needs no NEW GAME (%s)" % menu.options)
	main = await _open(ctx, [&"magic_cliffs"])
	menu = main.current.get_node("Menu")
	ctx.check(menu.options == PackedStringArray(["START", "NEW GAME", "OPTIONS", "QUIT"]), "It should come after START (%s)" % menu.options)
	ctx.check(menu.selected == 0, "with START still chosen first")
	var last_row: float = menu.position.y + (menu.options.size() - 1) * menu.line_spacing * menu.pixel_scale
	var bottom: float = last_row + PixelLabel.GLYPH_HEIGHT * menu.pixel_scale / 2.0
	var hint: Node2D = main.current.get_node("Hint")
	ctx.check(bottom < hint.position.y - PixelLabel.GLYPH_HEIGHT / 2.0, "QUIT should stay clear of the hint below it (%d)" % bottom)
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(2)
	ctx.check((main.current.get_node("OptionsMenu") as Node2D).visible, "OPTIONS should still open the options")


func test_it_asks_first_and_no_keeps_everything(ctx: TestContext) -> void:
	var main: Main = await _open(ctx, ALL)
	var title: Node = main.current
	var menu: PixelMenu = title.get_node("Menu")
	for key: Key in [KEY_SPACE, KEY_ENTER]:
		menu.selected = 0
		var question: ConfirmMenu = await _choose_new_game(ctx, main)
		ctx.check(question.visible and not menu.visible, "It should ask in the menu's place")
		await ctx.tap_key(key)
		await ctx.physics_frames(2)
		ctx.check(main.current == title and menu.visible and not question.visible, "%s should go back to the menu" % OS.get_keycode_string(key))
		ctx.check(Progress.load_cleared() == ALL and main.cleared == ALL, "with nothing cleared")


func test_yes_starts_over_from_the_story(ctx: TestContext) -> void:
	var main: Main = await _open(ctx, ALL)
	ctx.check((main.current as TitleScreen).with_hush, "Setup: Hush should be on the roof")
	VolumeSettings.set_level(VolumeSettings.MUSIC, 3)
	VolumeSettings.save()
	await _choose_new_game(ctx, main)
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	ctx.check(main.current is OpeningStory, "It should start like the first time")
	ctx.check(Progress.load_cleared().is_empty(), "with the save cleared (%s)" % [Progress.load_cleared()])
	VolumeSettings.load_saved()
	ctx.check(VolumeSettings.get_level(VolumeSettings.MUSIC) == 3, "but the volume kept")
	(main.current as OpeningStory).finished.emit(false)
	await ctx.physics_frames(3)
	var title := main.current as TitleScreen
	ctx.check(title.is_opening() and not title.with_hush, "Then the climb to the roof, without Hush")
	ctx.check((title.get_node("Menu") as PixelMenu).options.size() == 3, "and nothing left to clear")
	ctx.check(main.get_open_stages().size() == 3, "The final stage should be locked again")
