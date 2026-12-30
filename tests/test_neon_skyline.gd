extends RefCounted
## Neon City's skyline: rooftops with pits between them, from the top of the
## tower to the door, and an optional heart for each sister. Its boss has its
## own tests in test_neon_billboard.gd.

const LEVEL: String = "res://scenes/levels/neon_city.tscn"


func _load(ctx: TestContext) -> Node:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	return level


func _is_solid(level: Node2D, from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)  # world
	return not level.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## A sister on stage at a spot, untouchable, with full control. Presses E
## `swaps` times first (Evie is 1, Lucy 2).
func _place(ctx: TestContext, level: Node, swaps: int, at: Vector2) -> Sister:
	for i in swaps:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(20)
	var sister: Sister = (level.get_node("Party") as Party).get_active()
	sister.get_hurtbox().make_invulnerable(100.0)
	sister.global_position = at
	await ctx.physics_frames(15)
	return sister


## Runs right, jumping only at edges and walls. True if she gets to the door.
func _run_to_the_door(ctx: TestContext, level: Node, sister: Sister) -> bool:
	var door: StageDoor = level.get_node("StageDoor")
	var jump_left: int = 0
	ctx.press_key(KEY_D)
	for i in 1500:
		await ctx.physics_frames(1)
		if door.is_used:
			break
		if jump_left > 0:
			jump_left -= 1
			if jump_left == 0:
				ctx.release_key(KEY_SPACE)
		elif sister.is_on_floor():
			var ahead: Vector2 = sister.global_position + Vector2(8, 0)
			if not _is_solid(level, ahead, ahead + Vector2(0, 60)):
				ctx.press_key(KEY_SPACE)
				jump_left = 26
	if jump_left > 0:
		ctx.release_key(KEY_SPACE)
	ctx.release_key(KEY_D)
	return door.is_used


func test_each_sister_can_cross_with_the_shared_jump(ctx: TestContext) -> void:
	for turns in 3:
		var level: Node = await _load(ctx)
		for node in level.get_children():
			if node is PatrolBot or node is TurretBot or node is SwoopBot:
				node.queue_free()
		level.get_node("BossArena").queue_free()
		level.get_node("NeonBillboard").queue_free()
		var sister: Sister = await _place(ctx, level, turns, Vector2(1640, -390))
		var arrived: bool = await _run_to_the_door(ctx, level, sister)
		ctx.check(arrived, "%s should reach the door by running and jumping (got to %s)" % [sister.name, sister.global_position])
		ctx.check(sister.get_health().health == sister.get_health().max_health, "%s should not fall in on the way" % sister.name)


func test_a_pit_costs_one_health_and_returns_her_to_the_checkpoint(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var gigi: Sister = level.get_node("Gigi")
	var full: int = gigi.get_health().max_health
	var expected: int = full
	for name: String in ["CheckpointTower", "CheckpointSkyline"]:
		var checkpoint: Checkpoint = level.get_node(name)
		gigi.global_position = checkpoint.get_respawn_position()
		await ctx.physics_frames(5)
		ctx.check(checkpoint.is_lit(), "Touching %s should light it" % name)
		gigi.global_position = Vector2(2370, -390)  # Over a gap.
		expected -= 1
		for i in 90:
			await ctx.physics_frames(1)
			if gigi.get_health().health < expected + 1:
				break
		await ctx.physics_frames(30)
		ctx.check(gigi.get_health().health == expected, "Falling in should cost exactly 1 health (%d, not %d)" % [gigi.get_health().health, expected])
		ctx.check(gigi.global_position.distance_to(checkpoint.get_respawn_position()) < 12.0, "and put her back at %s (she is at %s)" % [name, gigi.global_position])


func test_a_team_knocked_out_up_here_respawns_whole_far_below(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var party: Party = level.get_node("Party")
	var checkpoint: Checkpoint = level.get_node("CheckpointTower")
	party.get_active().global_position = checkpoint.get_respawn_position()
	await ctx.physics_frames(5)
	party.get_active().global_position = Vector2(1900, -390)
	await ctx.physics_frames(10)
	for sister in party.members:
		sister.get_health().take_damage(sister.get_health().max_health)
	await ctx.physics_frames(80)
	# The tower's foot is hundreds of pixels below the skyline's screen, which
	# must not count as falling out of it.
	ctx.check(party.get_active().global_position.distance_to(checkpoint.get_respawn_position()) < 12.0, "The team should be back at the tower's checkpoint (%s)" % party.get_active().global_position)
	for sister in party.members:
		ctx.check(sister.get_health().health == sister.get_health().max_health, "%s should respawn at full health (%d)" % [sister.name, sister.get_health().health])
	ctx.check((level.get_node("RoomCamera") as RoomCamera).current_room.name == &"Tower1", "and the camera should be there with them")


func test_the_skyline_scrolls_with_her(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var camera: Camera2D = level.get_node("Camera2D")
	await _place(ctx, level, 0, Vector2(2500, -390))
	ctx.check(absf(camera.get_screen_center_position().x - 2500.0) < 10.0, "The camera should follow her across the roofs")
	ctx.check(camera.limit_bottom - camera.limit_top == 270, "and stay at one height")


func test_swoop_bots_never_guard_a_gap(ctx: TestContext) -> void:
	var level: Node = ctx.load_room(LEVEL)
	var homes: Dictionary[SwoopBot, Vector2] = {}
	for swoop in level.get_children().filter(func(n: Node) -> bool: return n is SwoopBot):
		homes[swoop] = swoop.position  # Before it starts to drift.
	await ctx.physics_frames(5)
	ctx.check(homes.size() == 2, "There should be two swoop bots")
	for swoop in homes:
		for offset in range(int(-swoop.guard_range), int(swoop.guard_range) + 1, 4):
			var from := homes[swoop] + Vector2(offset, 20)
			ctx.check(_is_solid(level, from, from + Vector2(0, 80)), "%s should guard solid roof only (x %.0f)" % [swoop.name, from.x])


func test_gigi_can_clear_the_high_bot_and_take_its_heart(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var bot: SwoopBot = level.get_node("SwoopBotSkyline")
	bot.guard_range = 0.0  # This is about her reach, not dodging.
	bot.drift_speed = 0.0
	bot.drop_chance = 0.0
	var heart: Node = level.get_node("HealthPickupHigh")
	var gigi: Sister = await _place(ctx, level, 0, Vector2(1964, -390))
	gigi.get_health().take_damage(1)
	ctx.press_key(KEY_W)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(40)
	ctx.check(not is_instance_valid(bot), "One rising slash from the roof should destroy it")
	ctx.check(not is_instance_valid(heart) and gigi.get_health().health == gigi.get_health().max_health, "and carry her up to the heart")


func test_evie_can_hit_the_high_turret_at_an_angle(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var turret: TurretBot = level.get_node("TurretBotHigh")
	level.get_node("PatrolBotSkyline").queue_free()
	await _place(ctx, level, 1, Vector2(2466, -390))
	ctx.press_key(KEY_W)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(30)
	ctx.check(turret.get_health().health < turret.get_health().max_health, "A diagonal star from the roof should hit the turret above")


func test_lucy_can_swing_up_to_her_heart(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	level.get_node("SwoopBotLast").queue_free()
	var heart: Node = level.get_node("HealthPickupSwing")
	var lucy: Sister = await _place(ctx, level, 2, Vector2(2762, -406))
	lucy.get_health().take_damage(1)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	ctx.press_key(KEY_D)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(16)
	ctx.press_key(KEY_L)
	await ctx.physics_frames(2)
	ctx.check(grapple.is_attached(), "The rope should catch the point from the small roof")
	for i in 200:
		await ctx.physics_frames(1)
		if grapple.is_attached() and lucy.velocity.x > 60.0 and lucy.velocity.y < -20.0 and lucy.global_position.x > grapple.get_anchor().x + 36.0:
			ctx.release_key(KEY_L)
		if not is_instance_valid(heart) or lucy.global_position.y > -330.0:
			break
	ctx.check(not is_instance_valid(heart), "Swinging and letting go should carry her to the heart (she is at %s)" % lucy.global_position)
