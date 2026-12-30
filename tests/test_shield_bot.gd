extends RefCounted
## The shield bot: its shield blocks from the front only, it shoves and then
## stands open, and every sister can beat it without the cannon.

const BOT_SCENE: PackedScene = preload("res://scenes/enemies/shield_bot.tscn")
const CANNON: GadgetKind = preload("res://assets/gadgets/cannon_arm.tres")
const FLOOR_Y: float = 234.0  # bot center when standing on the test room floor
const SWAPS: Dictionary[String, int] = {"Gigi": 0, "Evie": 1, "Lucy": 2}


## The test room with `sister_name` on stage and a shield bot `gap` px to her
## right, facing her. Returns [room, sister, bot].
func _duel(ctx: TestContext, sister_name: String, gap: float) -> Array:
	var room: Node = ctx.load_room()
	room.get_node("PatrolBot").free()
	await ctx.physics_frames(20)
	for i in SWAPS[sister_name]:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(16)  # past the swap cooldown
	var sister: Sister = room.get_node(sister_name)
	var bot: ShieldBot = BOT_SCENE.instantiate()
	bot.drop_chance = 0.0
	bot.position = Vector2(sister.global_position.x + gap, FLOOR_Y)
	room.add_child(bot)
	await ctx.physics_frames(2)
	return [room, sister, bot]


## Holds the bot still, guarding, whatever happens around it.
func _freeze(bot: ShieldBot) -> void:
	bot.set_physics_process(false)


func _health(bot: ShieldBot) -> int:
	return bot.get_health().health


func test_a_slash_from_the_front_bounces_off(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Gigi", 34.0)
	var bot: ShieldBot = duel[2]
	_freeze(bot)
	var clangs: Array[int] = [0]
	bot.deflected.connect(func() -> void: clangs[0] += 1)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(35)
	ctx.check(_health(bot) == 3, "The shield should stop the slash, health %d" % _health(bot))
	ctx.check(clangs[0] == 1, "One slash should clang once, got %d" % clangs[0])


func test_a_slash_from_behind_counts(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Gigi", 34.0)
	var bot: ShieldBot = duel[2]
	bot._face(1)
	_freeze(bot)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(35)
	ctx.check(_health(bot) == 2, "A slash in the back should hurt it, health %d" % _health(bot))


func test_a_star_stops_at_the_shield(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Evie", 90.0)
	var bot: ShieldBot = duel[2]
	_freeze(bot)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(25)
	var stars: Array = duel[0].get_children().filter(func(n: Node) -> bool: return n is Projectile)
	ctx.check(_health(bot) == 3 and stars.is_empty(), "The star should break on the shield")


func test_hopping_does_not_reach_over_the_shield(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Gigi", 34.0)
	var bot: ShieldBot = duel[2]
	_freeze(bot)
	await ctx.tap_key(KEY_SPACE)
	await ctx.physics_frames(3)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(40)
	ctx.check(_health(bot) == 3, "An air slash from in front should bounce off too")


func test_it_warns_shoves_and_stands_open(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Gigi", 48.0)
	var gigi: Sister = duel[1]
	var bot: ShieldBot = duel[2]
	gigi.get_hurtbox().make_invulnerable(100.0)
	var frames: Dictionary = {}
	var shove_from: float = 0.0
	var shove_to: float = 0.0
	for i in 150:
		await ctx.physics_frames(1)
		frames[bot.state] = frames.get(bot.state, 0) + 1
		if bot.state == ShieldBot.State.WARN:
			shove_from = bot.global_position.x
		if bot.state == ShieldBot.State.OPEN:
			shove_to = bot.global_position.x
			if frames[bot.state] == 20:
				break
	ctx.check(absi(frames.get(ShieldBot.State.WARN, 0) - 36) <= 2, "It should warn for 0.6 s, got %d frames" % frames.get(ShieldBot.State.WARN, 0))
	ctx.check(absf(shove_from - shove_to - 40.0) < 6.0, "It should shove about 40 px, got %.0f" % (shove_from - shove_to))
	ctx.check(not bot.is_guarded(), "Then it should stand open")
	bot.global_position.x = gigi.global_position.x + 34.0
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(25)
	ctx.check(_health(bot) == 2, "A slash from the front should count while it is open")


func test_the_shove_hurts(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Gigi", 45.0)
	await ctx.physics_frames(60)
	ctx.check(duel[1].get_health().health == duel[1].get_health().max_health - 1, "Standing in front of a shove should cost 1 health")


func test_it_turns_slowly_to_a_sister_behind(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Gigi", 70.0)
	var bot: ShieldBot = duel[2]
	bot._face(1)
	var frames: int = 0
	while bot.direction == 1 and frames < 100:
		await ctx.physics_frames(1)
		frames += 1
	ctx.check(frames >= 28 and frames <= 36, "Turning should take about 0.5 s, got %d frames" % frames)


func test_it_stays_on_its_ledge(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Gigi", 70.0)
	var bot: ShieldBot = duel[2]
	# On the high platform (256 to 336), with her far below, out of sight.
	bot.global_position = Vector2(296, 136)
	bot.walk_speed = 60.0
	for i in 300:
		await ctx.physics_frames(1)
		if bot.global_position.y > 150.0:
			break
	ctx.check(bot.global_position.y < 150.0, "It should turn at ledges")


func test_the_cannon_breaks_the_shield_for_good(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Gigi", 100.0)
	var gigi: Sister = duel[1]
	var bot: ShieldBot = duel[2]
	gigi.get_gadget_slot().take(CANNON)
	await ctx.tap_key(KEY_I)
	await ctx.physics_frames(45)
	ctx.check(not bot.has_shield() and _health(bot) == 3, "The shot should break the shield and stop there")
	ctx.check(not bot.get_node("Visual/Shield").visible, "The shield should be gone")
	await ctx.tap_key(KEY_I)
	await ctx.physics_frames(60)
	ctx.check(not is_instance_valid(bot), "The next shot should destroy it")


## Keeps pressing the keys a player would until the bot is destroyed.
## `step` presses keys for one short decision. Returns whether she won.
func _play(ctx: TestContext, duel: Array, step: Callable) -> bool:
	var sister: Sister = duel[1]
	var bot: ShieldBot = duel[2]
	for i in 90:
		if not is_instance_valid(bot):
			break
		await step.call(sister, bot)
	for key: Key in [KEY_A, KEY_D, KEY_SPACE]:
		ctx.release_key(key)
	return not is_instance_valid(bot) and not sister.get_health().is_dead() and sister.visible


## Turns her toward the bot.
func _face_bot(ctx: TestContext, sister: Sister, bot: ShieldBot) -> void:
	var side: int = 1 if bot.global_position.x > sister.global_position.x else -1
	if sister.facing != side:
		await ctx.tap_key(KEY_D if side == 1 else KEY_A, 1)


func _is_behind(sister: Sister, bot: ShieldBot) -> bool:
	return (sister.global_position.x - bot.global_position.x) * bot.direction < 0.0


func test_gigi_dashes_past_and_strikes(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Gigi", 60.0)
	var won: bool = await _play(ctx, duel, func(gigi: Sister, bot: ShieldBot) -> void:
		await _face_bot(ctx, gigi, bot)
		if not is_instance_valid(bot):
			return
		var gap: float = absf(bot.global_position.x - gigi.global_position.x)
		if _is_behind(gigi, bot) or not bot.is_guarded():
			if gap < 40.0:
				await ctx.tap_key(KEY_J)
				await ctx.physics_frames(24)
			else:
				await ctx.tap_key(KEY_D if gigi.facing == 1 else KEY_A, 3)
		elif gap < 45.0:
			await ctx.tap_key(KEY_L)
			await ctx.physics_frames(11)
		else:
			await ctx.physics_frames(3))
	ctx.check(won, "Gigi should beat it by dashing past")


func test_evie_slides_past_and_throws(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Evie", 60.0)
	var won: bool = await _play(ctx, duel, func(evie: Sister, bot: ShieldBot) -> void:
		await _face_bot(ctx, evie, bot)
		if not is_instance_valid(bot):
			return
		if _is_behind(evie, bot) or not bot.is_guarded():
			await ctx.tap_key(KEY_J)
			await ctx.physics_frames(12)
		elif absf(bot.global_position.x - evie.global_position.x) < 50.0:
			await ctx.tap_key(KEY_L)
			await ctx.physics_frames(21)
		else:
			await ctx.physics_frames(3))
	ctx.check(won, "Evie should beat it by sliding past")


func test_lucy_smashes_it_from_above(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Lucy", 60.0)
	var blocked: Array[StringName] = []
	(duel[2].get_node("Hurtbox") as Hurtbox).blocked.connect(func(_from: Vector2, attack: StringName) -> void: blocked.append(attack))
	var won: bool = await _play(ctx, duel, func(lucy: Sister, bot: ShieldBot) -> void:
		# Jump, jump again, steer over it, and come down on its head.
		await ctx.tap_key(KEY_SPACE, 14)
		await ctx.tap_key(KEY_SPACE, 14)
		for i in 40:
			if not is_instance_valid(bot) or lucy.is_on_floor():
				break
			var aside: float = bot.global_position.x - lucy.global_position.x
			if absf(aside) < 5.0:
				await ctx.tap_key(KEY_J)
				break
			await ctx.tap_key(KEY_D if aside > 0.0 else KEY_A, 1)
		for i in 60:
			if lucy.is_on_floor():
				break
			await ctx.physics_frames(1)
		await ctx.physics_frames(16))
	ctx.check(won, "Lucy should beat it by smashing it")
	ctx.check(not blocked.has(&"smash"), "Smashes from above should never bounce off")


func test_a_smash_in_front_of_the_shield_bounces_off(ctx: TestContext) -> void:
	var duel: Array = await _duel(ctx, "Lucy", 38.0)
	var bot: ShieldBot = duel[2]
	_freeze(bot)
	await ctx.tap_key(KEY_SPACE, 8)
	await ctx.tap_key(KEY_SPACE, 8)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(40)
	ctx.check(_health(bot) == 3, "Landing in front of it should not count as from above")


func test_its_practice_room_opens(ctx: TestContext) -> void:
	var room: Node = ctx.load_room("res://scenes/levels/shield_bot_room.tscn")
	await ctx.physics_frames(30)
	ctx.check(room.get_node("ShieldBot").is_on_floor(), "The bot should stand on the floor")
	ctx.check(room.has_node("CannonPickup"), "The cannon should be there to try on it")
