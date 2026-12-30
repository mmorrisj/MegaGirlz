extends RefCounted
## The opening's picture and song stay in step. When the game stutters, its
## music plays on, so they used to drift apart: in a browser the song could
## start over before the story was told.


## A stutter: the game stands still while real time, and the song, go on.
func _stutter(ctx: TestContext) -> void:
	OS.delay_msec(1200)
	await ctx.physics_frames(12)


func _gap(music: MusicPlayer, seconds: float) -> float:
	return absf(music.get_playback_position() - seconds)


func test_the_story_and_its_song_survive_a_stutter(ctx: TestContext) -> void:
	var story: OpeningStory = load("res://scenes/ui/opening_story.tscn").instantiate()
	ctx.add_room(story)
	await ctx.physics_frames(10)
	for i in 2:
		await _stutter(ctx)
	var music: MusicPlayer = story.get_node("Music")
	ctx.check(_gap(music, story.get_elapsed()) < 0.6, "The song should be with the story (song %.1f s, story %.1f s)" % [music.get_playback_position(), story.get_elapsed()])


func test_the_climb_and_its_song_survive_a_stutter(ctx: TestContext) -> void:
	var title: TitleScreen = load("res://scenes/ui/title_screen.tscn").instantiate()
	title.play_opening = true
	ctx.add_room(title)
	await ctx.physics_frames(10)
	await _stutter(ctx)
	var music: MusicPlayer = title.get_node("Music")
	ctx.check(title.is_opening() and music.get_playback_position() < 0.9, "The song should be with the climb (%.1f s)" % music.get_playback_position())
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(10)
	var before: float = music.get_playback_position()
	OS.delay_msec(500)
	await ctx.physics_frames(5)
	ctx.check(not title.is_opening() and music.get_playback_position() > before + 0.3, "Once the menu shows, the song should be left alone")


func test_a_song_in_step_is_left_alone(ctx: TestContext) -> void:
	var music := MusicPlayer.new()
	music.song = load("res://assets/audio/music/story.tres")
	ctx.add_room(music)
	ctx.check(not music.keep_time(0.05), "A few hundredths of a second can't be heard")
	ctx.check(music.keep_time(8.0), "Seconds can")
	ctx.check(not music.keep_time(8.05), "Once corrected, it is in step")
	ctx.check(not music.keep_time(music.stream.get_length()), "A scene that outlasts its song lets it loop")


func test_the_first_click_starts_the_song_in_step(ctx: TestContext) -> void:
	var music := MusicPlayer.new()
	music.song = load("res://assets/audio/music/story.tres")
	ctx.add_room(music)
	music.keep_time(5.0)
	music._is_held_back = true  # As in a browser.
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	for i in 2:
		music._input(click)
		ctx.check(music.keep_time(5.0) == (i == 0), "Only the first click should start it again")


func test_the_web_page_silences_a_hidden_tab(ctx: TestContext) -> void:
	var presets := ConfigFile.new()
	if presets.load("res://export_presets.cfg") != OK:
		return  # An exported game doesn't carry its presets.
	for section in presets.get_sections():
		if presets.get_value(section, "platform", "") == "Web":
			var head: String = presets.get_value(section + ".options", "html/head_include", "")
			ctx.check(head.contains("visibilitychange") and head.contains("suspend()") and head.contains("resume()"), "The browser stops a hidden game but not its music, so the page must")


func test_the_name_waits_for_the_song(ctx: TestContext) -> void:
	var title: TitleScreen = load("res://scenes/ui/title_screen.tscn").instantiate()
	title.play_opening = true
	ctx.add_room(title)
	await ctx.physics_frames(60)
	# The game got a little ahead while the scene loaded: too little to jump for.
	var music: MusicPlayer = title.get_node("Music")
	music._started_msec += 80
	var started: int = 0
	var logo: Node2D = title.get_node("Name")
	for i in 420:
		started = music._started_msec  # A stutter on the way up may move it.
		await ctx.physics_frames(1)
		if logo.visible:
			break
	var heard: float = music._started_from + (Time.get_ticks_msec() - music._started_msec) / 1000.0
	var beat: float = music.song.get_intro_seconds()
	ctx.check(logo.visible and heard >= beat - 0.01 and heard < beat + 0.12, "The name should land on the beat that is heard (%.2f s, not %.2f)" % [beat, heard])
	ctx.check(music._started_msec == started, "and the song should play straight through it")
