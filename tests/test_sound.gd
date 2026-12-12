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
