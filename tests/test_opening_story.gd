extends RefCounted
## The story told before the title: its lines, the Heart breaking, and how it
## hands over to the title.


func _open(ctx: TestContext) -> Main:
	return ctx.load_room("res://scenes/main.tscn") as Main


func test_the_story_leads_into_the_climb(ctx: TestContext) -> void:
	var main: Main = _open(ctx)
	var story: OpeningStory = main.current
	var rows: Array[Node] = story.get_node("Text").get_children()
	var seen: Array[String] = []
	var frames: int = 0
	var broke_at: int = -1
	while main.current == story and frames < 2400:
		await ctx.physics_frames(1)
		frames += 1
		if main.current != story:
			break
		var text: String = " ".join(rows.map(func(row: PixelLabel) -> String: return row.text)).strip_edges()
		if seen.is_empty() or seen[-1] != text:
			seen.append(text)
		if broke_at < 0 and (story.get_node("Heart/Left") as Node2D).position.x < -1.0:
			broke_at = seen.size() - 1
	var expected: Array = Array(story_lines(main)).map(func(line: String) -> String: return line.replace("|", " "))
	ctx.check(seen == expected, "Every line should be shown, in order: %s" % [seen])
	ctx.check(not seen.is_empty() and seen[-1] == "ALL BUT THREE.", "ALL BUT THREE should stand alone, at the end")
	ctx.check(broke_at == 2, "The Heart should break as Hush arrives, not on line %d" % broke_at)
	var title := main.current as TitleScreen
	ctx.check(title != null and title.is_opening(), "Then the camera should climb the tower")
	if title:
		ctx.check((title.get_node("Camera") as Camera2D).position.y > 900.0, "starting far below the sisters")


func story_lines(main: Main) -> PackedStringArray:
	var fresh: OpeningStory = main.story_scene.instantiate()
	var lines: PackedStringArray = fresh.lines
	fresh.free()
	return lines


func test_every_line_fits_and_can_be_read(ctx: TestContext) -> void:
	var main: Main = _open(ctx)
	var story: OpeningStory = main.current
	ctx.check(story.lines.size() == story.line_bars.size(), "Every line needs its number of bars")
	for i in story.lines.size():
		var shown: float = story.line_bars[i] * story.get_bar_seconds()
		var typing: float = story.lines[i].length() / story.typing_speed
		ctx.check(shown - typing > 1.0, "Line %d should stay a while once it is typed" % i)
		var texts: PackedStringArray = story.lines[i].split("|")
		ctx.check(texts.size() <= story.get_node("Text").get_child_count(), "Line %d has too many rows" % i)
		for text in texts:
			var label := PixelLabel.new()
			label.pixel_scale = 2
			label.text = text
			ctx.check(label.get_text_size().x <= 464, "%s should fit on the screen" % text)
			label.free()
			for letter in text.replace(" ", ""):
				ctx.check(PixelLabel.FONT.has(letter), "The font has no %s" % letter)
	ctx.check(story.get_node("Music").song.get_stream().get_length() >= story.get_line_start(story.lines.size()) - 0.1,
		"The song should last as long as the story")


func test_any_button_skips_to_the_menu_without_choosing(ctx: TestContext) -> void:
	for key: Key in [KEY_SPACE, KEY_J, KEY_ENTER]:
		var main: Main = _open(ctx)
		await ctx.physics_frames(20)
		await ctx.tap_key(key)
		await ctx.physics_frames(6)
		var title := main.current as TitleScreen
		ctx.check(title != null and not title.is_opening(), "%s should skip to the menu, not past it" % OS.get_keycode_string(key))
		if title:
			ctx.check((title.get_node("Menu") as PixelMenu).visible, "The menu should be showing")


func test_it_is_told_once_per_run(ctx: TestContext) -> void:
	var main: Main = _open(ctx)
	await ctx.physics_frames(5)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(4)
	main.show_title()
	await ctx.physics_frames(3)
	ctx.check(main.current is TitleScreen and not (main.current as TitleScreen).is_opening(), "Coming back to the title should go straight to the menu")
