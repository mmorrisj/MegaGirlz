extends RefCounted
## After the last boss: the ending's story, the rooftop with the credits, and
## the title with Hush on the roof.


## The game with the final stage just finished.
func _finish_the_game(ctx: TestContext) -> Main:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	main.start_stage(main.stages.back())
	await ctx.physics_frames(3)
	main.current.emit_signal(&"finished")
	await ctx.physics_frames(3)
	return main


func test_the_final_stage_leads_through_the_ending_to_the_title(ctx: TestContext) -> void:
	var main: Main = await _finish_the_game(ctx)
	var story := main.current as EndingStory
	ctx.check(story != null, "Finishing the last stage should tell the ending")
	ctx.check(Progress.load_cleared().has(&"heart_tower"), "It should be saved before the ending, not after")
	var rows: Array[Node] = story.get_node("Text").get_children()
	var hush: HushVisual = story.get_node("Hush")
	var seen: Array[String] = []
	for i in 1500:
		await ctx.physics_frames(1)
		if main.current != story:
			break
		var text: String = " ".join(rows.map(func(row: PixelLabel) -> String: return row.text))
		if seen.is_empty() or seen[-1] != text:
			seen.append(text)
			if seen.size() == 2:
				ctx.check(not hush.is_masked(), "Her mask should be off by the second line")
			if seen.size() == 4:
				ctx.check((story.get_node("Heart") as HeartPieces).is_whole() and story.get_node("Heart/Left").position == Vector2.ZERO, "The Heart should be whole by the last line")
	ctx.check(seen.size() == 4 and seen[0].begins_with("BEHIND THE MASK") and seen[3].ends_with("FOUR DAUGHTERS."), "All four lines should be told, in order: %s" % [seen])
	var credits := main.current as CreditsScreen
	ctx.check(credits != null, "Then the credits should roll")
	var music: MusicPlayer = credits.get_node("Music")
	ctx.check(absf(music.get_heard_seconds() - credits.song_from) < 1.0 and credits.song_from > 15.0, "carrying on the story's song")


func test_every_line_fits_and_can_be_read(ctx: TestContext) -> void:
	var main: Main = await _finish_the_game(ctx)
	var story: EndingStory = main.current
	ctx.check(story.lines.size() == story.line_bars.size(), "Every line needs its number of bars")
	for i in story.lines.size():
		ctx.check(story.line_bars[i] * story.get_bar_seconds() - story.lines[i].length() / story.typing_speed > 1.0, "Line %d should stay a while once it is typed" % i)
		for text in story.lines[i].split("|"):
			_check_fits(ctx, text, 2, 464)
	var credits: CreditsScreen = main.credits_scene.instantiate()
	for row in credits.rows:
		_check_fits(ctx, row.trim_prefix("="), 1, 116)
	credits.free()


func _check_fits(ctx: TestContext, text: String, pixel_scale: int, width: int) -> void:
	var label := PixelLabel.new()
	label.pixel_scale = pixel_scale
	label.text = text
	ctx.check(label.get_text_size().x <= width, "%s should fit" % text)
	label.free()
	for letter in text.replace(" ", ""):
		ctx.check(PixelLabel.FONT.has(letter), "The font has no %s" % letter)


func test_the_credits_roll_and_end_by_themselves(ctx: TestContext) -> void:
	var main: Main = await _finish_the_game(ctx)
	main.current.emit_signal(&"finished", false)
	await ctx.physics_frames(3)
	var credits: CreditsScreen = main.current
	ctx.check((credits.get_node("Rooftop/Sisters/Hush") as Node2D).visible, "Hush should stand with the others")
	var named: String = " ".join(credits.rows)
	for pack: String in ["MAGIC CLIFFS", "WARPED CITY", "MEGA BOT", "ANSIMUZ"]:
		ctx.check(named.contains(pack), "They should name %s" % pack)
	var roll: Node2D = credits.get_node("Roll")
	ctx.check(roll.position.y > 270.0, "They should start below the screen")
	credits.roll_speed = 400.0  # The real speed takes half a minute.
	await ctx.physics_frames(140)
	var last: Node2D = roll.get_child(-1)
	ctx.check(absf(last.global_position.y - 141.0) < 12.0, "The thanks should stop in the middle (y %.0f)" % last.global_position.y)
	ctx.check(credits.get_roll_seconds() == 0.0 and main.current == credits, "and stay")


func test_a_press_skips_the_story_and_another_the_credits(ctx: TestContext) -> void:
	var main: Main = await _finish_the_game(ctx)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(30)
	ctx.check(main.current is CreditsScreen, "One press should go on to the rooftop, not past it")
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(4)
	var title := main.current as TitleScreen
	ctx.check(title != null and not title.is_opening(), "Another should end at the title")
	ctx.check(title != null and (title.get_node("Menu") as PixelMenu).visible, "with its menu ready")


func test_hush_stays_on_the_roof_from_then_on(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	ctx.check(not (main.current.get_node("Rooftop/Sisters/Hush") as Node2D).visible, "Before, there should be three")
	Progress.save_cleared([&"heart_tower"])
	main = ctx.load_game()
	await ctx.physics_frames(3)
	for part: String in ["Hush", "HushHair"]:
		ctx.check((main.current.get_node("Rooftop/Sisters/" + part) as Node2D).visible, "In the next game too, %s should be there" % part)
	ctx.check(not (main.current.get_node("Rooftop") as Rooftop).is_sunrise, "The title should keep its sunset")
