extends RefCounted
## Sound effects: recipes synthesize short retro sounds in code, and
## SfxPlayer components play them when gameplay signals fire.

const BOT_SCENE: PackedScene = preload("res://scenes/enemies/patrol_bot.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/props/health_pickup.tscn")


## How many sounds using `recipe` are playing right now.
func _playing(ctx: TestContext, recipe_path: String) -> int:
	var stream: AudioStreamWAV = (load(recipe_path) as SfxRecipe).get_stream()
	return ctx.tree.root.get_children().filter(
		func(n: Node) -> bool: return n is AudioStreamPlayer and n.stream == stream).size()


func test_recipe_synthesizes_a_clean_sound(ctx: TestContext) -> void:
	for path in ["res://assets/audio/sfx/jump.tres", "res://assets/audio/sfx/explosion.tres"]:
		var recipe: SfxRecipe = load(path)
		var stream: AudioStreamWAV = recipe.synthesize()
		var samples: int = stream.data.size() / 2
		ctx.check(stream.format == AudioStreamWAV.FORMAT_16_BITS and not stream.stereo, "%s should be 16-bit mono" % path)
		ctx.check(absf(stream.get_length() - recipe.duration) < 0.01, "%s should last its duration (%.3f s)" % [path, stream.get_length()])
		var peak: int = 0
		for i in samples:
			peak = maxi(peak, absi(stream.data.decode_s16(i * 2)))
		ctx.check(peak > 32767 * recipe.volume * 0.5 and peak <= int(32767 * recipe.volume) + 1,
			"%s should be audible but never louder than its volume (peak %d)" % [path, peak])
		# Starting and ending at silence avoids clicks.
		ctx.check(absi(stream.data.decode_s16(0)) < 200 and absi(stream.data.decode_s16((samples - 1) * 2)) < 200,
			"%s should fade in and out" % path)
		ctx.check(stream.data == recipe.synthesize().data, "%s should sound the same every time" % path)


func test_sister_actions_make_sounds(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	await ctx.physics_frames(20)
	await ctx.tap_key(KEY_SPACE)
	ctx.check(_playing(ctx, "res://assets/audio/sfx/jump.tres") == 1, "Jumping should play the jump sound")
	await ctx.physics_frames(40)
	await ctx.tap_key(KEY_J)
	ctx.check(_playing(ctx, "res://assets/audio/sfx/slash.tres") == 1, "Slashing should play the slash sound")
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(2)
	ctx.check(_playing(ctx, "res://assets/audio/sfx/swap.tres") >= 1, "Swapping should play the swap sound")
	await ctx.physics_frames(30)
	ctx.check(_playing(ctx, "res://assets/audio/sfx/jump.tres") == 0, "Finished sounds should be freed")


func test_explosion_outlives_the_bot(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	await ctx.physics_frames(5)
	var bot: PatrolBot = BOT_SCENE.instantiate()
	bot.walk_speed = 0.0
	bot.position = Vector2(400, 200)
	room.add_child(bot)
	await ctx.physics_frames(5)
	bot.get_health().take_damage(bot.get_health().max_health)
	await ctx.physics_frames(2)
	ctx.check(not is_instance_valid(bot), "The bot should be gone")
	ctx.check(_playing(ctx, "res://assets/audio/sfx/explosion.tres") == 1, "Its explosion should keep playing after it's freed")


func test_collecting_a_heart_chimes(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	gigi.get_health().take_damage(1)
	var pickup: HealthPickup = PICKUP_SCENE.instantiate()
	pickup.position = gigi.global_position
	room.add_child(pickup)
	await ctx.physics_frames(3)
	ctx.check(_playing(ctx, "res://assets/audio/sfx/pickup.tres") == 1, "Collecting a heart should chime")


## Counts how often the ability's sound player for `cue` plays.
func _count_plays(ability: Node, sound_name: String) -> Array[int]:
	var count: Array[int] = [0]
	var player: SfxPlayer = ability.get_node(sound_name)
	player.played.connect(func() -> void: count[0] += 1)
	return count


func test_dash_and_slide_make_sounds(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	await ctx.physics_frames(20)
	var dashes: Array[int] = _count_plays(room.get_node("Gigi/Dash"), "DashedSound")
	await ctx.tap_key(KEY_L)
	ctx.check(dashes[0] == 1, "Gigi's dash should play its sound once (played %d)" % dashes[0])
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(10)
	var slides: Array[int] = _count_plays(room.get_node("Evie/Slide"), "SlidSound")
	await ctx.tap_key(KEY_L)
	ctx.check(slides[0] == 1, "Evie's slide should play its sound once (played %d)" % slides[0])


func test_lucy_air_jump_plunge_and_smash_make_sounds(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_Q)
	await ctx.physics_frames(15)
	var kit: Node = room.get_node("Lucy/DoubleJump")
	var air_jumps: Array[int] = _count_plays(kit, "AirJumpedSound")
	var plunges: Array[int] = _count_plays(kit, "PlungedSound")
	var smashes: Array[int] = _count_plays(kit, "SmashedSound")
	await ctx.tap_key(KEY_SPACE, 15)
	await ctx.physics_frames(4)
	await ctx.tap_key(KEY_SPACE, 6)
	ctx.check(air_jumps[0] == 1, "The air jump should play its sound (played %d)" % air_jumps[0])
	await ctx.tap_key(KEY_X)
	ctx.check(plunges[0] == 1, "Starting the smash should play the plunge sound")
	await ctx.physics_frames(40)
	ctx.check(smashes[0] == 1, "Hitting the ground should play the smash sound (played %d)" % smashes[0])


func test_grapple_catch_and_release_make_sounds(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var lucy: Sister = room.get_node("Lucy")
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_Q)
	await ctx.physics_frames(15)
	lucy.global_position = Vector2(56, 220)
	await ctx.physics_frames(5)
	var grapple: Node = lucy.get_node("Grapple")
	var catches: Array[int] = _count_plays(grapple, "AttachedSound")
	var releases: Array[int] = _count_plays(grapple, "ReleasedSound")
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(16)
	ctx.press_key(KEY_L)
	await ctx.physics_frames(3)
	ctx.check(catches[0] == 1, "Catching a point should play the catch sound (played %d)" % catches[0])
	ctx.check(releases[0] == 0, "Nothing should play the release sound yet")
	ctx.release_key(KEY_L)
	await ctx.physics_frames(4)
	ctx.check(releases[0] == 1, "Letting go should play the release sound (played %d)" % releases[0])
	ctx.release_key(KEY_SPACE)


func test_sounds_are_synthesized_before_they_are_played(ctx: TestContext) -> void:
	# A fresh copy: the shared recipes may be cached by an earlier test.
	var recipe: SfxRecipe = load("res://assets/audio/sfx/explosion.tres").duplicate()
	ctx.check(not recipe.is_synthesized(), "A fresh recipe should start without its sound")
	var player := SfxPlayer.new()
	player.recipe = recipe
	ctx.tree.root.add_child(player)
	ctx.check(recipe.is_synthesized(), "Loading the player should build the sound, not the first play")
	player.free()
	var level: Node = ctx.load_room("res://scenes/levels/magic_cliffs.tscn")
	await ctx.physics_frames(1)
	var players: Array[Node] = level.find_children("*", "Node", true, false).filter(
		func(n: Node) -> bool: return n is SfxPlayer)
	ctx.check(players.size() > 10, "The stage should have its sound players (%d)" % players.size())
	for node: SfxPlayer in players:
		ctx.check(node.recipe and node.recipe.is_synthesized(), "%s should be ready to play" % node.get_path())
