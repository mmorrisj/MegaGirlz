extends RefCounted
## Sister health: enemies hurt the active sister on contact, with knockback,
## a short stun, and a moment of blinking invulnerability.

const BOT_SCENE: PackedScene = preload("res://scenes/enemies/patrol_bot.tscn")


## Test room with Gigi (active) settled, and a still bot placed on her.
func _bot_on_gigi(ctx: TestContext) -> Array:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	var bot: PatrolBot = BOT_SCENE.instantiate()
	bot.walk_speed = 0.0
	bot.position = Vector2(gigi.global_position.x + 6.0, 234.0)
	room.add_child(bot)
	return [room, gigi, bot]


func test_touching_a_bot_hurts_the_active_sister(ctx: TestContext) -> void:
	var setup: Array = await _bot_on_gigi(ctx)
	var gigi: Sister = setup[1]
	var bot: PatrolBot = setup[2]
	await ctx.physics_frames(3)
	ctx.check(gigi.get_health().health == gigi.get_health().max_health - 1, "Touching the bot should cost 1 health (health %d)" % gigi.get_health().health)
	ctx.check(gigi.is_stunned(), "She should be stunned for a moment")
	ctx.check(gigi.get_sprite().animation == &"hurt", "The hurt pose should show, got %s" % gigi.get_sprite().animation)
	ctx.check(gigi.velocity.x < 0.0, "She should be knocked away from the bot (vx %.0f)" % gigi.velocity.x)
	ctx.check(gigi.get_hurtbox().is_invulnerable(), "She should be briefly invulnerable")
	await ctx.physics_frames(30)
	ctx.check(not gigi.is_stunned(), "The stun should wear off")
	ctx.check(is_instance_valid(bot), "Setup: the bot is still there")


func test_staying_in_contact_hurts_again_only_after_invulnerability(ctx: TestContext) -> void:
	var setup: Array = await _bot_on_gigi(ctx)
	var gigi: Sister = setup[1]
	var bot: PatrolBot = setup[2]
	var max_health: int = gigi.get_health().max_health
	# Keep the bot on her for ~1.3 s: hits at the start and after 1 s.
	for i in 80:
		bot.global_position = gigi.global_position + Vector2(0, 14)
		await ctx.physics_frames(1)
		if i == 50:
			ctx.check(gigi.get_health().health == max_health - 1, "No second hit while invulnerable (health %d)" % gigi.get_health().health)
	ctx.check(gigi.get_health().health == max_health - 2, "Still touching after invulnerability should hit again (health %d)" % gigi.get_health().health)


func test_she_blinks_while_invulnerable(ctx: TestContext) -> void:
	var setup: Array = await _bot_on_gigi(ctx)
	var gigi: Sister = setup[1]
	var bot: PatrolBot = setup[2]
	var visual: CanvasItem = gigi.get_node("SquashPivot/Visual")
	await ctx.physics_frames(2)
	bot.queue_free()
	var faded: bool = false
	for i in 30:
		await ctx.physics_frames(1)
		faded = faded or visual.modulate.a < 1.0
	ctx.check(faded, "She should blink while invulnerable")
	await ctx.physics_frames(60)
	ctx.check(is_equal_approx(visual.modulate.a, 1.0), "The blink should stop when invulnerability ends")


func test_offstage_sisters_cant_be_hurt(ctx: TestContext) -> void:
	var setup: Array = await _bot_on_gigi(ctx)
	var room: Node = setup[0]
	await ctx.physics_frames(5)
	for sister_name in ["Evie", "Lucy"]:
		var sister: Sister = room.get_node(sister_name)
		ctx.check(sister.get_health().health == sister.get_health().max_health, "%s is off stage and should not be hurt" % sister_name)


func test_getting_hurt_drops_lucys_rope(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var lucy: Sister = room.get_node("Lucy")
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	await ctx.physics_frames(20)
	await ctx.tap_key(KEY_Q)
	await ctx.physics_frames(10)
	lucy.global_position = Vector2(56, 220)
	await ctx.physics_frames(5)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(16)
	ctx.press_key(KEY_L)
	await ctx.physics_frames(3)
	ctx.check(grapple.is_attached(), "Setup: Lucy is swinging")
	var bot: PatrolBot = BOT_SCENE.instantiate()
	bot.walk_speed = 0.0
	bot.gravity = 0.0
	bot.position = lucy.global_position + Vector2(0, 14)
	room.add_child(bot)
	await ctx.physics_frames(3)
	ctx.check(not grapple.is_attached(), "Getting hurt should drop the rope")
	ctx.check(lucy.get_health().health == lucy.get_health().max_health - 1, "Lucy should have lost 1 health")


func test_smash_and_slide_plow_through_enemies(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var evie: Sister = room.get_node("Evie")
	await ctx.physics_frames(20)
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(15)
	var bot: PatrolBot = BOT_SCENE.instantiate()
	bot.walk_speed = 0.0
	bot.position = Vector2(evie.global_position.x + 40.0, 234.0)
	room.add_child(bot)
	await ctx.physics_frames(3)
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(20)
	ctx.check(evie.get_health().health == evie.get_health().max_health, "Sliding into a bot should not hurt Evie (health %d)" % evie.get_health().health)
	ctx.check(bot.get_health().health < bot.get_health().max_health, "The slide should hit the bot")
