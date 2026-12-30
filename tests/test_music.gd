extends RefCounted
## Music: ChiptuneSong loops written as text and synthesized in code, played
## by a MusicPlayer on the title and the stage.

const SONGS: Array[String] = [
	"res://assets/audio/music/stage.tres",
	"res://assets/audio/music/title.tres",
	"res://assets/audio/music/harbor.tres",
	"res://assets/audio/music/city.tres",
	"res://assets/audio/music/ending.tres",
	"res://assets/audio/music/climb.tres",
	"res://assets/audio/music/hush.tres",
]


func _steps(channel: ChiptuneChannel) -> int:
	return channel.notes.replace("\n", " ").split(" ", false).size()


func test_note_names_map_to_pitches(ctx: TestContext) -> void:
	ctx.check(is_equal_approx(ChiptuneSong.note_hz("A4"), 440.0), "A4 is 440 Hz")
	ctx.check(absf(ChiptuneSong.note_hz("C5") - 523.25) < 0.01, "C5 is 523.25 Hz")
	ctx.check(is_equal_approx(ChiptuneSong.note_hz("A#3"), ChiptuneSong.note_hz("Bb3")), "A#3 and Bb3 are the same note")
	ctx.check(is_equal_approx(ChiptuneSong.note_hz("A5"), 880.0), "An octave up doubles the pitch")
	ctx.check(ChiptuneSong.note_hz("H4") == 0.0 and ChiptuneSong.note_hz(".") == 0.0, "Anything else is no pitch")


func test_songs_loop_cleanly(ctx: TestContext) -> void:
	for path in SONGS:
		var song: ChiptuneSong = load(path)
		var steps: int = _steps(song.channels[0])
		for channel in song.channels:
			# A channel shorter or longer than the rest (a typo) would drift
			# out of step with them every time the song loops.
			ctx.check(_steps(channel) == steps, "%s: every channel should have %d steps (one has %d)" % [path.get_file(), steps, _steps(channel)])
			for token in channel.notes.replace("\n", " ").split(" ", false):
				ctx.check(token == "." or token == "-" or ChiptuneSong.note_hz(token) > 0.0,
					"%s: '%s' is not a note" % [path.get_file(), token])
		var stream: AudioStreamWAV = song.synthesize()
		var data: PackedByteArray = stream.data  # Reading stream.data copies it, so read it once.
		ctx.check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_end == data.size() / 2,
			"%s should loop over the whole song" % path.get_file())
		ctx.check(absf(stream.get_length() - steps * song.step_seconds()) < 0.01, "%s should last its steps" % path.get_file())
		var peak: int = 0
		for i in data.size() / 2:
			peak = maxi(peak, absi(data.decode_s16(i * 2)))
		ctx.check(peak > 8000 and peak < 32767, "%s should be audible without clipping (peak %d)" % [path.get_file(), peak])
		ctx.check(song.get_stream() == song.get_stream(), "%s should be synthesized once and reused" % path.get_file())


func test_loud_peaks_are_rounded_off(ctx: TestContext) -> void:
	ctx.check(ChiptuneSong.limit(0.5) == 0.5 and ChiptuneSong.limit(-0.5) == -0.5, "Quiet samples should be left alone")
	ctx.check(ChiptuneSong.limit(0.9) > ChiptuneSong.limit(0.8), "Louder should stay louder")
	ctx.check(ChiptuneSong.limit(5.0) < 1.0 and ChiptuneSong.limit(-5.0) > -1.0, "Nothing should clip")


func test_an_intro_plays_once(ctx: TestContext) -> void:
	var song: ChiptuneSong = load("res://assets/audio/music/title.tres")
	var stream: AudioStreamWAV = song.get_stream()
	ctx.check(song.intro_steps == 64, "The title song should build up for 4 bars")
	ctx.check(stream.loop_begin == int(round(song.get_intro_seconds() * stream.mix_rate)), "It should loop back to the end of its intro")
	ctx.check(song.get_intro_seconds() > 6.0 and song.get_intro_seconds() < 8.0, "The intro should last about 7 seconds")
	var plain: ChiptuneSong = load("res://assets/audio/music/stage.tres")
	ctx.check(plain.get_intro_seconds() == 0.0 and plain.get_stream().loop_begin == 0, "A song without an intro should loop whole")


func test_title_and_stage_play_their_music(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	var title_music: MusicPlayer = main.current.get_node("Music")
	ctx.check(title_music.playing and title_music.song.resource_path.ends_with("title.tres"), "The title should play its song")
	ctx.check(title_music.get_playback_position() >= title_music.song.get_intro_seconds() - 0.1, "Without the opening it should start at the main tune")
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	var select_music: MusicPlayer = main.current.get_node("Music")
	ctx.check(select_music.playing and select_music.song.resource_path.ends_with("title.tres"), "Stage select should play the title song")
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(5)
	var stage_music: MusicPlayer = main.current.get_node("Music")
	ctx.check(stage_music.playing and stage_music.song.resource_path.ends_with("stage.tres"), "The stage should play its song")
	ctx.check(not is_instance_valid(title_music), "The title music should stop with the title")
	await ctx.tap_key(KEY_ENTER)
	ctx.check(ctx.tree.paused and stage_music.playing and stage_music.can_process(), "The music should keep playing while paused")
	await ctx.tap_key(KEY_ENTER)


func test_each_stage_has_its_own_song(ctx: TestContext) -> void:
	var songs: Array[String] = []
	for level in ["res://scenes/levels/magic_cliffs.tscn", "res://scenes/levels/sunset_harbor.tscn", "res://scenes/levels/neon_city.tscn", "res://scenes/levels/heart_tower.tscn"]:
		var room: Node = ctx.load_room(level)
		await ctx.physics_frames(2)
		var music: MusicPlayer = room.get_node("Music")
		ctx.check(music.playing, "%s should play music" % level.get_file())
		songs.append(music.song.resource_path.get_file())
	# The final stage starts with the city's: it stands in the city. See
	# test_tower_music.gd for its own two.
	ctx.check(", ".join(songs) == "stage.tres, harbor.tres, city.tres, city.tres", "Each stage should play its own song (got %s)" % ", ".join(songs))


func test_stage_songs_are_built_ahead(ctx: TestContext) -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	for info: StageInfo in main.stages:
		var level: Node = info.scene.instantiate()
		ctx.check(info.song != null and info.song == (level.get_node("Music") as MusicPlayer).song, "%s should name the song it plays" % info.id)
		level.free()
	main.free()
	var song: ChiptuneSong = (load("res://assets/audio/music/title.tres") as ChiptuneSong).duplicate()
	song.channels = [song.channels[0]]
	song.prepare()
	song.prepare()  # Asking twice is harmless.
	var built: AudioStreamWAV = song.get_stream()
	ctx.check(built != null and built.data == song.synthesize().data, "A song built in the background should be the same")
	ctx.check(song.get_stream() == built, "and be reused")


func test_music_fades_when_the_boss_falls(ctx: TestContext) -> void:
	var level: Node = ctx.load_room("res://scenes/levels/magic_cliffs.tscn")
	var music: MusicPlayer = level.get_node("Music")
	var gigi: Sister = level.get_node("Gigi")
	await ctx.physics_frames(2)
	gigi.global_position = Vector2(3342, 1114)
	gigi.get_hurtbox().make_invulnerable(100.0)
	await ctx.physics_frames(10)
	await ctx.tap_key(KEY_D, 25)
	var boss: GuardianBot = level.get_node("GuardianBot")
	boss.get_health().take_damage(boss.get_health().max_health)
	await ctx.physics_frames(90)
	ctx.check(not music.playing, "The stage music should fade out and stop once the boss is beaten")
