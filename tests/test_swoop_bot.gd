extends RefCounted
## The swoop bot: hovers, warns, dives through where the sister stood, rests.

const SWOOP_SCENE: PackedScene = preload("res://scenes/enemies/swoop_bot.tscn")
const HOVER_HEIGHT: float = 46.0  # above a standing sister's center
## The test room's open stretch, clear of its floating platforms.
const OPEN_X: float = 340.0


func _gigi(ctx: TestContext, at_x: float = OPEN_X) -> Sister:
	var gigi: Sister = ctx.load_room().get_node("Gigi")
	gigi.global_position.x = at_x
	await ctx.physics_frames(20)
	return gigi


func _spawn(sister: Sister, offset_x: float) -> SwoopBot:
	var bot: SwoopBot = SWOOP_SCENE.instantiate()
	bot.drop_chance = 0.0
	bot.position = sister.global_position + Vector2(offset_x, -HOVER_HEIGHT)
	sister.get_parent().add_child(bot)
	return bot


## Waits up to `frames` for the bot to reach `state`; false if it never does.
func _reaches(ctx: TestContext, bot: SwoopBot, state: SwoopBot.State, frames: int = 150) -> bool:
	for i in frames:
		if bot.state == state:
			return true
		await ctx.physics_frames(1)
	return false


func test_warns_then_dives_and_hurts_her_if_she_stays(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	var bot: SwoopBot = _spawn(gigi, -50.0)
	var glow: AnimatedSprite2D = bot.get_node("Visual/Glow")
	var calm: float = glow.self_modulate.r
	ctx.check(await _reaches(ctx, bot, SwoopBot.State.WARN), "It should notice her")
	var warned: int = 0
	var brightest: float = 0.0
	while bot.state == SwoopBot.State.WARN:
		await ctx.physics_frames(1)
		warned += 1
		brightest = maxf(brightest, glow.self_modulate.r)
	ctx.check(warned >= int(bot.warn_time * 60.0) - 1, "It should warn before diving (%d frames)" % warned)
	ctx.check(brightest > calm * 1.5, "Its eye should brighten as a warning")
	ctx.check(bot.state == SwoopBot.State.DIVE, "Then it should dive")
	var lowest: float = bot.global_position.y
	while bot.state == SwoopBot.State.DIVE:
		await ctx.physics_frames(1)
		lowest = maxf(lowest, bot.global_position.y)
	ctx.check(gigi.global_position.y - lowest < 30.0, "The dive should come down to her")
	ctx.check(gigi.get_health().health == gigi.get_health().max_health - 1, "Standing still should cost her 1 health")


func test_moving_away_dodges_the_dive(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	var bot: SwoopBot = _spawn(gigi, 50.0)
	ctx.check(await _reaches(ctx, bot, SwoopBot.State.DIVE), "It should dive")
	# Away from it, faster than it comes down.
	ctx.press_key(KEY_A)
	await ctx.physics_frames(30)
	ctx.release_key(KEY_A)
	await ctx.physics_frames(30)
	ctx.check(gigi.get_health().health == gigi.get_health().max_health, "Running from the spot should dodge the dive")


func test_climbs_back_and_rests_after_a_dive(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	var bot: SwoopBot = _spawn(gigi, 50.0)
	var hover_y: float = bot.global_position.y
	ctx.check(await _reaches(ctx, bot, SwoopBot.State.REST, 300), "It should rest after its dive")
	ctx.check(absf(bot.global_position.y - hover_y) < 2.0, "back at hover height")
	var rested: int = 0
	while bot.state == SwoopBot.State.REST:
		await ctx.physics_frames(1)
		rested += 1
	ctx.check(rested >= int(bot.rest_time * 60.0) - 1, "It should hover still for a moment (%d frames)" % rested)


func test_ignores_a_sister_in_the_air_or_far_away(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx, 80.0)
	var far: SwoopBot = _spawn(gigi, OPEN_X - 80.0)
	await ctx.physics_frames(60)
	ctx.check(far.state == SwoopBot.State.HOVER, "It should ignore a sister out of range")
	far.free()
	gigi.global_position.x = OPEN_X
	await ctx.physics_frames(5)
	gigi.set_physics_process(false)  # Hangs in the air, not on the floor.
	gigi.global_position.y -= 15.0
	gigi.velocity = Vector2.ZERO
	gigi.move_and_slide()
	var near: SwoopBot = _spawn(gigi, 40.0)
	await ctx.physics_frames(60)
	ctx.check(near.state == SwoopBot.State.HOVER, "It should not go for a sister in the air")


func test_drifts_around_its_place(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx, 80.0)
	var bot: SwoopBot = _spawn(gigi, OPEN_X - 80.0)
	var home: Vector2 = bot.global_position
	var left: float = 0.0
	var right: float = 0.0
	for i in 240:
		await ctx.physics_frames(1)
		left = minf(left, bot.global_position.x - home.x)
		right = maxf(right, bot.global_position.x - home.x)
		ctx.check(absf(bot.global_position.y - home.y) <= bot.bob_height + 1.0, "It should keep its height")
	ctx.check(left < -bot.drift_range + 3.0 and right > bot.drift_range - 3.0, "It should drift both ways (%.0f to %.0f)" % [left, right])
	ctx.check(maxf(-left, right) < bot.drift_range + 3.0, "but not far (%.0f to %.0f)" % [left, right])


func test_a_hit_breaks_off_the_dive(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	var bot: SwoopBot = _spawn(gigi, 60.0)
	ctx.check(await _reaches(ctx, bot, SwoopBot.State.DIVE), "It should dive")
	await ctx.physics_frames(5)
	(bot.get_node("Hurtbox") as Hurtbox).receive_hit(1, gigi.global_position, &"shuriken")
	ctx.check(bot.state == SwoopBot.State.CLIMB, "A hit should end the dive")
	ctx.check(await _reaches(ctx, bot, SwoopBot.State.REST), "Then it should climb and rest")


func test_out_of_reach_of_a_ground_slash_but_not_a_rising_one(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	var bot: SwoopBot = _spawn(gigi, 14.0)
	bot.drift_speed = 0.0
	bot.guard_range = 0.0  # Never attacks: this is about her reach.
	var destroyed: Array[bool] = [false]
	bot.destroyed.connect(func() -> void: destroyed[0] = true)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(50)
	ctx.check(bot.get_health().health == bot.get_health().max_health, "A ground slash should pass under it")
	ctx.press_key(KEY_W)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(30)
	ctx.check(destroyed[0], "One rising slash should destroy it")


func test_two_stars_from_below_destroy_it(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(15)
	var evie: Sister = gigi.get_parent().get_node("Evie")
	var bot: SwoopBot = _spawn(evie, 6.0)
	bot.drift_speed = 0.0
	bot.guard_range = 0.0
	var destroyed: Array[bool] = [false]
	bot.destroyed.connect(func() -> void: destroyed[0] = true)
	ctx.press_key(KEY_W)
	for i in 2:
		await ctx.physics_frames(2)
		await ctx.tap_key(KEY_J)
		await ctx.physics_frames(30)
	ctx.check(destroyed[0], "Two stars thrown straight up should destroy it")


func test_level_has_three_with_room_to_fly(ctx: TestContext) -> void:
	var level: Node = ctx.load_room("res://scenes/levels/magic_cliffs.tscn")
	var bots: Array = level.get_children().filter(func(n: Node) -> bool: return n is SwoopBot)
	ctx.check(bots.size() == 3, "Magic Cliffs should have three swoop bots, has %d" % bots.size())
	var starts: Array = bots.map(func(b: SwoopBot) -> Vector2: return b.global_position)
	await ctx.physics_frames(120)
	for i in bots.size():
		var bot: SwoopBot = bots[i]
		ctx.check(bot.global_position.distance_to(starts[i]) < bot.drift_range + 6.0, "%s should hover where it was placed" % bot.name)
