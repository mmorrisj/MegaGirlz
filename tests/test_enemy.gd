extends RefCounted
## The patrol bot enemy and the damage path: hitboxes and projectiles hurt
## it, it flashes, the game freezes for a moment, and enough hits destroy it.

const BOT_SCENE: PackedScene = preload("res://scenes/enemies/patrol_bot.tscn")
const FLOOR_Y: float = 234.0  # bot center when standing on the test room floor


func _spawn_bot(room: Node, at: Vector2, walk_speed: float = 0.0, direction: int = -1) -> PatrolBot:
	var bot: PatrolBot = BOT_SCENE.instantiate()
	bot.walk_speed = walk_speed
	bot.direction = direction
	bot.position = at
	room.add_child(bot)
	return bot


## Gigi (active at start) settled on the floor with a still bot just ahead.
func _gigi_facing_bot(ctx: TestContext) -> Array:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	var bot: PatrolBot = _spawn_bot(room, Vector2(gigi.position.x + 30.0, FLOOR_Y))
	await ctx.physics_frames(20)
	return [room, gigi, bot]


func test_sword_slash_hits_once_flashes_and_freezes(ctx: TestContext) -> void:
	var setup: Array = await _gigi_facing_bot(ctx)
	var bot: PatrolBot = setup[2]
	var visual: CanvasItem = bot.get_node("Visual/Body")
	var x_before: float = bot.global_position.x
	var flashed: bool = false
	var froze: bool = false
	await ctx.tap_key(KEY_J)
	for i in 50:
		await ctx.physics_frames(1)
		flashed = flashed or visual.self_modulate.r > 1.5
		froze = froze or HitStop.is_active()
	ctx.check(bot.get_health().health == bot.get_health().max_health - 1, "One slash should deal exactly 1 damage (health %d)" % bot.get_health().health)
	ctx.check(flashed, "A hit should flash the bot")
	ctx.check(froze, "A hit should freeze the game for a moment")
	ctx.check(not HitStop.is_active(), "The freeze should end")
	ctx.check(bot.global_position.x > x_before + 3.0, "A hit should knock the bot away from Gigi")


func test_three_slashes_destroy_the_bot(ctx: TestContext) -> void:
	var setup: Array = await _gigi_facing_bot(ctx)
	var room: Node = setup[0]
	var gigi: Sister = setup[1]
	var bot: PatrolBot = setup[2]
	var destroyed: Array[bool] = [false]
	bot.destroyed.connect(func() -> void: destroyed[0] = true)
	# Sparks free themselves after their burst, so count them as they appear.
	var sparks: Array[int] = [0]
	room.child_entered_tree.connect(func(n: Node) -> void:
		if n is CPUParticles2D:
			sparks[0] += 1)
	for i in 3:
		# Keep it in reach despite the knockback.
		if is_instance_valid(bot):
			bot.global_position.x = gigi.global_position.x + 30.0
		await ctx.tap_key(KEY_J)
		await ctx.physics_frames(50)
	ctx.check(destroyed[0], "Three hits should destroy the bot")
	ctx.check(not is_instance_valid(bot), "A destroyed bot should leave the scene")
	ctx.check(sparks[0] > 0, "It should burst into sparks")


func test_shuriken_hits_the_bot_and_vanishes(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var evie: Sister = room.get_node("Evie")
	await ctx.physics_frames(20)
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(15)
	var bot: PatrolBot = _spawn_bot(room, Vector2(evie.global_position.x + 90.0, FLOOR_Y))
	await ctx.physics_frames(5)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(30)
	ctx.check(bot.get_health().health == bot.get_health().max_health - 1, "A shuriken should deal 1 damage")
	var stars: Array = room.get_children().filter(func(n: Node) -> bool: return n is Projectile)
	ctx.check(stars.is_empty(), "The shuriken should vanish on hitting the bot")


func test_smash_hits_harder(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var lucy: Sister = room.get_node("Lucy")
	await ctx.physics_frames(20)
	await ctx.tap_key(KEY_Q)
	await ctx.physics_frames(15)
	await ctx.tap_key(KEY_SPACE, 10)
	await ctx.tap_key(KEY_SPACE, 2)
	# Spawned beneath her once she is in the air: touching it on the ground
	# would hurt her before the smash.
	var bot: PatrolBot = _spawn_bot(room, Vector2(lucy.global_position.x, FLOOR_Y))
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(40)
	var smash_damage: int = (lucy.get_node("DoubleJump") as DoubleJumpAbility).smash_damage
	ctx.check(bot.get_health().health == bot.get_health().max_health - smash_damage, "The smash should deal %d damage (health %d)" % [smash_damage, bot.get_health().health])
	ctx.check(lucy.get_health().health == lucy.get_health().max_health, "Smashing onto the bot should not hurt Lucy")


func test_bot_turns_at_a_wall(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	# Open floor from x 32; the left wall ends there.
	var bot: PatrolBot = _spawn_bot(room, Vector2(60, FLOOR_Y), 60.0, -1)
	var turned: bool = false
	var min_x: float = bot.global_position.x
	for i in 90:
		await ctx.physics_frames(1)
		turned = turned or bot.direction == 1
		min_x = minf(min_x, bot.global_position.x)
	ctx.check(turned, "The bot should turn around at the wall")
	ctx.check(min_x > 32.0, "The bot should not pass into the wall (reached x %.0f)" % min_x)
	ctx.check(bot.global_position.x > min_x + 10.0, "After turning it should walk away from the wall")


func test_bot_turns_at_a_ledge(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	# On the high platform (x 256-336, top y 144), walking toward its right edge.
	var bot: PatrolBot = _spawn_bot(room, Vector2(320, 138), 60.0, 1)
	await ctx.physics_frames(120)
	ctx.check(bot.global_position.y < 145.0, "The bot should stay on the platform (y %.0f)" % bot.global_position.y)
	ctx.check(bot.global_position.x > 256.0 and bot.global_position.x < 336.0, "The bot should patrol within the platform (x %.0f)" % bot.global_position.x)


func test_slide_hits_the_bot(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var evie: Sister = room.get_node("Evie")
	await ctx.physics_frames(20)
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(15)
	var bot: PatrolBot = _spawn_bot(room, Vector2(evie.global_position.x + 50.0, FLOOR_Y))
	await ctx.physics_frames(5)
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(30)
	ctx.check(bot.get_health().health < bot.get_health().max_health, "Sliding into the bot should damage it")


func test_level_bots_stay_on_their_ground(ctx: TestContext) -> void:
	for level in ["res://scenes/levels/test_room.tscn", "res://scenes/levels/magic_cliffs.tscn", "res://scenes/levels/sunset_harbor.tscn", "res://scenes/levels/neon_city.tscn"]:
		var room: Node = ctx.load_room(level)
		var bots: Array = room.get_children().filter(func(n: Node) -> bool: return n is PatrolBot)
		ctx.check(not bots.is_empty(), "%s should have at least one bot" % level.get_file())
		var start_y: Array = bots.map(func(b: PatrolBot) -> float: return b.global_position.y)
		await ctx.physics_frames(300)
		for i in bots.size():
			var bot: PatrolBot = bots[i]
			ctx.check(bot.is_on_floor() and absf(bot.global_position.y - start_y[i]) < 12.0,
				"%s: %s should patrol its ground, not fall off (y %.0f -> %.0f)" % [level.get_file(), bot.name, start_y[i], bot.global_position.y])
		await ctx.reset()


func test_sprite_walks_and_stops_when_stunned(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var bot: PatrolBot = _spawn_bot(room, Vector2(300.0, FLOOR_Y))
	bot.walk_speed = 30.0  # as in patrol_bot.tscn; _spawn_bot makes it stand still
	await ctx.physics_frames(20)
	var body: AnimatedSprite2D = bot.get_node("Visual/Body")
	var glow: AnimatedSprite2D = bot.get_node("Visual/Glow")
	ctx.check(body.animation == &"walk" and body.is_playing(), "It should show its walk while walking (%s)" % body.animation)
	# The planted foot slides back 4 px a frame, so the feet only grip the
	# ground if the animation speed matches the walk speed.
	var foot_speed: float = 4.0 * body.sprite_frames.get_animation_speed(&"walk")
	ctx.check(is_equal_approx(foot_speed, bot.walk_speed), "Its feet should not skate (%.1f vs %.1f px/s)" % [foot_speed, bot.walk_speed])
	bot.get_health().max_health = 9
	bot.get_health().restore()
	bot.get_node("Hurtbox").receive_hit(1, bot.global_position + Vector2(20, 0))
	await ctx.physics_frames(8)
	ctx.check(body.animation == &"idle" and glow.animation == &"idle", "Skidding from a hit, it should stop stepping (%s)" % body.animation)
	await ctx.physics_frames(30)
	ctx.check(body.animation == &"walk" and glow.animation == &"walk", "Then it should walk on")
