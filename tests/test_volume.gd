extends RefCounted
## The options screen, on the title and in the pause menu: music and sound
## volume, heard right away and remembered after the game closes.

const MAIN: String = "res://scenes/main.tscn"


func _bus_db(bus: StringName) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))


func _is_muted(bus: StringName) -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(bus))


## The game on the title's options screen.
func _open_title_options(ctx: TestContext) -> Main:
	var main: Main = ctx.load_room(MAIN)
	await ctx.physics_frames(3)
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	return main


func test_music_and_sounds_use_their_own_bus(ctx: TestContext) -> void:
	for bus in [VolumeSettings.MUSIC, VolumeSettings.SFX]:
		ctx.check(AudioServer.get_bus_index(bus) > 0, "default_bus_layout.tres should have a %s bus" % bus)
	var level: Node = ctx.load_room("res://scenes/levels/magic_cliffs.tscn")
	await ctx.physics_frames(2)
	ctx.check((level.get_node("Music") as MusicPlayer).bus == VolumeSettings.MUSIC, "Songs should play on the music bus")
	var sounds: Array[Node] = level.find_children("*", "SfxPlayer", true, false)
	ctx.check(sounds.size() > 5 and sounds.all(func(s: SfxPlayer) -> bool: return s.bus == VolumeSettings.SFX), "Every sound should play on the sound bus")


func test_levels_run_from_silent_to_unchanged(ctx: TestContext) -> void:
	VolumeSettings.set_level(VolumeSettings.MUSIC, 10)
	ctx.check(is_zero_approx(_bus_db(VolumeSettings.MUSIC)), "Full volume should leave the mix as it was made")
	var last: float = 0.0
	for level in range(9, 0, -1):
		VolumeSettings.set_level(VolumeSettings.MUSIC, level)
		ctx.check(_bus_db(VolumeSettings.MUSIC) < last and not _is_muted(VolumeSettings.MUSIC), "Level %d should be quieter, not silent" % level)
		last = _bus_db(VolumeSettings.MUSIC)
	VolumeSettings.set_level(VolumeSettings.MUSIC, -3)
	ctx.check(VolumeSettings.get_level(VolumeSettings.MUSIC) == 0 and _is_muted(VolumeSettings.MUSIC), "0 should be the lowest, and silent")
	VolumeSettings.set_level(VolumeSettings.MUSIC, 1)
	ctx.check(not _is_muted(VolumeSettings.MUSIC), "Turning it up again should bring it back")
	ctx.check(VolumeSettings.get_level(VolumeSettings.SFX) == 10 and is_zero_approx(_bus_db(VolumeSettings.SFX)), "The sounds should be left alone")


func test_title_options_change_both_and_are_remembered(ctx: TestContext) -> void:
	var main: Main = await _open_title_options(ctx)
	var options: OptionsMenu = main.current.get_node("OptionsMenu")
	var menu: PixelMenu = main.current.get_node("Menu")
	ctx.check(options.visible and not menu.visible, "OPTIONS should take the menu's place")
	for i in 3:
		await ctx.tap_key(KEY_A)
	await ctx.tap_key(KEY_D)
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_A)
	await ctx.physics_frames(2)
	ctx.check(options.get_node("MusicBar").level == 8 and options.get_node("SoundBar").level == 9, "Left and right should change the row chosen (%d, %d)" % [options.get_node("MusicBar").level, options.get_node("SoundBar").level])
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_A)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	ctx.check(main.current is TitleScreen and menu.visible and not options.visible and menu.selected == 1, "BACK should return to OPTIONS on the title")
	# As if the game was closed: nothing left but the file.
	VolumeSettings.set_level(VolumeSettings.MUSIC, 10)
	VolumeSettings.set_level(VolumeSettings.SFX, 10)
	ctx.load_room(MAIN)
	await ctx.physics_frames(2)
	ctx.check(VolumeSettings.get_level(VolumeSettings.MUSIC) == 8 and VolumeSettings.get_level(VolumeSettings.SFX) == 9, "The next game should start with them")
	ctx.check(_bus_db(VolumeSettings.MUSIC) < _bus_db(VolumeSettings.SFX) and _bus_db(VolumeSettings.SFX) < 0.0, "and be heard that way")


func test_options_in_the_pause_menu(ctx: TestContext) -> void:
	var main: Main = ctx.load_room(MAIN)
	await ctx.physics_frames(3)
	main.start_stage(main.stages[0])
	await ctx.physics_frames(20)
	var pause: PauseMenu = main.get_node("PauseMenu")
	var options: OptionsMenu = pause.get_node("OptionsMenu")
	await ctx.tap_key(KEY_ENTER)
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_S)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	ctx.check(options.is_visible_in_tree() and not pause.get_node("Menu").visible, "OPTIONS should open over the pause menu")
	await ctx.tap_key(KEY_A)
	ctx.check(VolumeSettings.get_level(VolumeSettings.MUSIC) == 9, "It should work while the game is paused")
	await ctx.tap_key(KEY_ENTER)
	await ctx.physics_frames(2)
	ctx.check(not options.visible and pause.get_node("Menu").visible and pause.is_open and ctx.tree.paused, "Pause should go back to the pause menu, not to the game")
	await ctx.tap_key(KEY_ENTER)
	await ctx.physics_frames(2)
	ctx.check(not pause.is_open and not ctx.tree.paused, "and from there resume")


func test_damaged_settings_mean_full_volume(ctx: TestContext) -> void:
	for text in ["nonsense", "{\"music_volume\": \"loud\"}", "{\"music_volume\": 99}"]:
		VolumeSettings.set_level(VolumeSettings.MUSIC, 2)
		var file: FileAccess = FileAccess.open(VolumeSettings.path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		VolumeSettings.load_saved()
		ctx.check(VolumeSettings.get_level(VolumeSettings.MUSIC) == 10, "%s should mean full volume" % text)
