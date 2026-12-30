extends RefCounted
## The game's opening after the story (see test_opening_story.gd): the camera climbs the skyscraper to the sisters, the
## name lands on the beat, then the menu appears. Any button skips it.


func _open(ctx: TestContext) -> TitleScreen:
	var main: Main = ctx.load_room("res://scenes/main.tscn")
	(main.current as OpeningStory).finished.emit(false)  # straight to the climb
	await ctx.physics_frames(3)
	return main.current


func test_the_camera_climbs_to_the_sisters_then_the_menu(ctx: TestContext) -> void:
	var title: TitleScreen = await _open(ctx)
	var camera: Camera2D = title.get_node("Camera")
	var logo: Node2D = title.get_node("Name")
	var menu: PixelMenu = title.get_node("Menu")
	ctx.check(title.is_opening() and camera.position.y == title.climb_height, "The camera should start far below the roof")
	ctx.check(not logo.visible and not menu.visible, "with no name or menu yet")
	var last: float = camera.position.y
	var climbed_back: bool = false
	var name_frame: int = -1
	var menu_frame: int = -1
	for frame in range(3, 600):
		await ctx.physics_frames(1)
		climbed_back = climbed_back or camera.position.y > last
		last = camera.position.y
		if name_frame < 0 and logo.visible:
			name_frame = frame
			ctx.check(camera.position.y == 0.0, "The camera should be on the roof before the name lands")
			ctx.check(not menu.visible, "The menu should wait a moment after the name")
		if menu.visible:
			menu_frame = frame
			break
	ctx.check(not climbed_back, "The camera should only go up")
	var beat: float = (title.get_node("Music") as MusicPlayer).song.get_intro_seconds()
	ctx.check(absf(name_frame / 60.0 - beat) < 0.15, "The name should land as the main tune starts (%.2f s, not %.2f)" % [beat, name_frame / 60.0])
	ctx.check(menu_frame > name_frame and not title.is_opening(), "The menu should end the opening")
	for sister_name in ["Evie", "Gigi", "Lucy"]:
		var sister: Sister = title.get_node("Rooftop/Sisters/" + sister_name)
		var body: AnimatedSprite2D = sister.get_node("SquashPivot/Visual/Sprite")
		ctx.check(sister.is_on_floor() and body.animation == &"idle", "%s should stand on the roof" % sister_name)


func test_any_button_skips_without_choosing_start(ctx: TestContext) -> void:
	for key: Key in [KEY_SPACE, KEY_J, KEY_L, KEY_E, KEY_ENTER]:
		var title: TitleScreen = await _open(ctx)
		await ctx.physics_frames(10)
		await ctx.tap_key(key)
		await ctx.physics_frames(4)
		var main: Main = title.get_parent()
		ctx.check(main.current == title and not title.is_opening(), "%s should skip to the menu, not past it" % OS.get_keycode_string(key))
		ctx.check((title.get_node("Menu") as PixelMenu).visible and (title.get_node("Name") as Node2D).visible, "The name and menu should show at once")
		ctx.check((title.get_node("Camera") as Camera2D).position.y == 0.0, "The camera should be on the roof")
		var music: MusicPlayer = title.get_node("Music")
		ctx.check(music.get_playback_position() >= music.song.get_intro_seconds() - 0.1, "The music should skip ahead too")
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	ctx.check(ctx.tree.root.find_children("*", "StageSelect", true, false).size() == 1, "The next press should choose START")


func test_it_plays_once_per_run(ctx: TestContext) -> void:
	var title: TitleScreen = await _open(ctx)
	var main: Main = title.get_parent()
	main.show_title()
	await ctx.physics_frames(2)
	ctx.check(main.current != title and not (main.current as TitleScreen).is_opening(), "Coming back to the title should go straight to the menu")
	ctx.check((main.current.get_node("Menu") as PixelMenu).visible, "with the menu showing")


func test_the_sisters_stand_firm(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(5)
	for sister_name in ["Evie", "Gigi", "Lucy"]:
		var sister: Sister = main.current.get_node("Rooftop/Sisters/" + sister_name)
		var body: AnimatedSprite2D = sister.get_node("SquashPivot/Visual/Sprite")
		var pivot: Node2D = sister.get_node("SquashPivot")
		var place: Vector2 = body.global_position
		var moved: bool = false
		for i in 90:
			await ctx.physics_frames(1)
			moved = moved or body.animation != &"idle" or body.frame != 0 or body.global_position != place or pivot.scale != Vector2.ONE
		ctx.check(not moved, "%s should not bob or bounce" % sister_name)


func test_the_whole_head_of_hair_streams(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(2)
	var heads: Array[Node] = main.current.find_children("*", "WindHair", true, false)
	heads = heads.filter(func(hair: WindHair) -> bool: return not hair.plaited)
	heads = heads.filter(func(hair: WindHair) -> bool: return hair.is_visible_in_tree())
	ctx.check(heads.size() == 3, "Each sister should have hair in the wind")
	for hair: WindHair in heads:
		ctx.check(hair.sister != null and hair.position.distance_to(hair.sister.position) < 1.0, "%s should sit on its sister" % hair.name)
		var over_the_face: int = 0
		for index in hair.strands.size():
			var strand: Vector4i = hair.strands[index]
			if strand.x >= 0:
				over_the_face += 1
			ctx.check(_swing(hair, index, 0) == 0.0, "%s: a root should not move" % hair.name)
			ctx.check(_swing(hair, index, strand.z - 1) > 3.0, "%s: a tip should swing in the wind" % hair.name)
		ctx.check(over_the_face >= 3, "%s should start at the hairline, not only behind the head" % hair.name)


func test_evies_front_braid_blows_in_the_wind(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(2)
	var braid: WindHair = main.current.get_node("Rooftop/Sisters/EvieBraid")
	ctx.check(braid.plaited and braid.sister.name == "Evie", "It should be a braid, and Evie's")
	ctx.check(_swing(braid, 0, 0) == 0.0, "It should stay attached to her shoulder")
	ctx.check(_swing(braid, 0, braid.strands[0].z - 1) > 3.0, "Its end should swing")
	# The still braid in her sprite would show through behind the moving one.
	var windswept: Image = braid.sister.body_frames.get_frame_texture(&"idle", 0).get_image()
	var usual: Sister = (load("res://scenes/characters/evie.tscn") as PackedScene).instantiate()
	var still: Image = usual.body_frames.get_frame_texture(&"idle", 0).get_image()
	usual.free()
	var on_the_braid := Vector2i(70, 71)
	ctx.check(still.get_pixelv(on_the_braid).a == 1.0, "In the game she should keep her usual braid")
	ctx.check(windswept.get_pixelv(on_the_braid).a == 0.0, "On the title her still braid should be gone")


## How far a point on a strand travels up and down over a few seconds.
func _swing(hair: WindHair, index: int, along: int) -> float:
	var low: float = INF
	var high: float = -INF
	for i in 200:
		var sway: float = hair.get_sway(index, along, i * 0.05)
		low = minf(low, sway)
		high = maxf(high, sway)
	return high - low
