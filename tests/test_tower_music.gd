extends RefCounted
## The final stage's own songs: the timed climb's and Hush's.


func _playing(level: Node) -> String:
	var music: MusicPlayer = level.get_node("Music")
	return music.song.resource_path.get_file() if music.playing and music.volume_db > -7.0 else ""


func test_the_climb_has_its_song_for_every_try(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(3740, 208))
	var dark: RisingDark = level.get_node("RisingDark")
	var music: MusicPlayer = level.get_node("Music")
	var party: Party = level.get_node("Party")
	party.respawn_point = Vector2(3740, 208)
	ctx.check(_playing(level) == "city.tres", "On the way there the stage's song should play")
	for i in 2:
		await ClimbPilot.new(ctx, level).walk_to(3800)
		await ctx.physics_frames(60)
		ctx.check(dark.is_climbing() and _playing(level) == "climb.tres", "Try %d should play the climb's song (%s)" % [i + 1, _playing(level)])
		ctx.check(absf(music.get_heard_seconds() - dark.get_elapsed()) < 0.4, "from its start (%.1f s in, %.1f s climbed)" % [music.get_heard_seconds(), dark.get_elapsed()])
		party.respawn_team()
		await ctx.physics_frames(90)
		ctx.check(not dark.is_climbing() and _playing(level) == "city.tres", "Back below, the stage's song should return (%s)" % _playing(level))


func test_the_last_chorus_starts_as_the_countdown_turns_red(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(3740, 208))
	var dark: RisingDark = level.get_node("RisingDark")
	var song: ChiptuneSong = load("res://assets/audio/music/climb.tres")
	var total: float = dark.start_delay + dark.get_time_left()
	var bar: float = 16 * song.step_seconds()
	ctx.check(absf(30 * bar - (total - 10.0)) < 0.3, "Bar 31 should start with 10 s left (%.1f and %.1f)" % [30 * bar, total - 10.0])
	ctx.check(song.synthesize().get_length() > total, "The song should not run out before the climb")


func test_the_climb_song_is_in_step_after_a_pause(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(3740, 208))
	await ClimbPilot.new(ctx, level).walk_to(3800)
	await ctx.physics_frames(60)
	var dark: RisingDark = level.get_node("RisingDark")
	ctx.tree.paused = true
	await ctx.tree.create_timer(1.5).timeout
	ctx.tree.paused = false
	await ctx.physics_frames(2)
	ctx.check(absf((level.get_node("Music") as MusicPlayer).get_heard_seconds() - dark.get_elapsed()) < 0.4, "The song should not have run ahead of the climb")


func test_hush_has_her_song_and_silence_around_it(ctx: TestContext) -> void:
	var level: Node = await HushFight.enter(ctx, 0, 4400)
	var arena: BossArena = level.get_node("BossArena")
	var party: Party = level.get_node("Party")
	party.respawn_point = Vector2(3968, HushFight.FLOOR_Y - 20.0)
	level.get_node("RisingDark").call("_escape")
	await ctx.physics_frames(110)
	ctx.check(_playing(level) == "", "After the climb it should fall silent (%s)" % _playing(level))
	for i in 2:
		arena._on_trigger_body_entered(party.get_active())
		await ctx.physics_frames(5)
		ctx.check(_playing(level) == "hush.tres" and (level.get_node("Music") as MusicPlayer).get_heard_seconds() < 0.6, "Fight %d should start her song (%s)" % [i + 1, _playing(level)])
		if i == 0:
			party.respawn_team()
			await ctx.physics_frames(110)
			ctx.check(_playing(level) == "", "Losing should end it")
	HushFight.boss(level).get_health().take_damage(1000)
	await ctx.physics_frames(110)
	ctx.check(_playing(level) == "", "Beating her should end it")


func test_songs_build_a_little_each_frame_without_threads(ctx: TestContext) -> void:
	var songs: Array[ChiptuneSong] = []
	var builders: Array[SongBuilder] = []
	for i in 2:
		var song := (load("res://assets/audio/music/hush.tres") as ChiptuneSong).duplicate() as ChiptuneSong
		song.channels = [song.channels[i], song.channels[6]]
		songs.append(song)
		builders.append(SongBuilder.new(song))
		builders[i].start(false)
	var frames: int = 0
	while not builders[0].is_done() and frames < 1000:
		var before: int = Time.get_ticks_usec()
		SongBuilder._work_on_queue()
		ctx.check(Time.get_ticks_usec() - before < 60000, "A frame's share should be small")
		frames += 1
	ctx.check(frames > 5, "It should take several frames (%d)" % frames)
	ctx.check(not builders[1].is_done(), "Songs should be built one after the other")
	for i in 2:
		ctx.check(builders[i].finish().data == songs[i].synthesize().data, "The song should come out the same")
	await ctx.physics_frames(3)
	ctx.check(SongBuilder._queue.is_empty(), "Nothing should be left waiting")
