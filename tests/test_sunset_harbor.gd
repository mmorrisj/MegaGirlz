extends RefCounted
## Sunset Harbor: the dock, the crane yard, the rooftops and the door that ends
## it (its boss has its own tests in test_harbor_crane.gd), its water and its layered sunset.

const LEVEL: String = "res://scenes/levels/sunset_harbor.tscn"


func _load(ctx: TestContext) -> Node:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	return level


func _is_solid(level: Node2D, from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)  # world
	return not level.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Runs right, jumping only at edges and walls. True if the cargo hall's
## repair post is reached (test_cargo_hall.gd goes on from there).
func _run_to_the_hall(ctx: TestContext, level: Node, sister: Sister) -> bool:
	var checkpoint: Checkpoint = level.get_node("CargoRoom1/RepairPost")
	var jump_left: int = 0
	ctx.press_key(KEY_D)
	for i in 1300:
		await ctx.physics_frames(1)
		if checkpoint.is_lit():
			break
		if jump_left > 0:
			jump_left -= 1
			if jump_left == 0:
				ctx.release_key(KEY_SPACE)
		elif sister.is_on_floor():
			var ahead: Vector2 = sister.global_position + Vector2(8, 0)
			var edge: bool = not _is_solid(level, ahead, ahead + Vector2(0, 60))
			var wall: bool = _is_solid(level, sister.global_position + Vector2(0, 14), sister.global_position + Vector2(26, 14))
			if edge or wall:
				ctx.press_key(KEY_SPACE)
				jump_left = 26
	if jump_left > 0:
		ctx.release_key(KEY_SPACE)
	ctx.release_key(KEY_D)
	return checkpoint.is_lit()


func test_each_sister_can_cross_with_the_shared_jump(ctx: TestContext) -> void:
	for turns in 3:
		var level: Node = await _load(ctx)
		for node in level.get_children():
			if node is PatrolBot or node is SwoopBot or node is TurretBot:
				node.queue_free()
		for i in turns:
			await ctx.tap_key(KEY_E)
			await ctx.physics_frames(20)
		var sister: Sister = (level.get_node("Party") as Party).get_active()
		var arrived: bool = await _run_to_the_hall(ctx, level, sister)
		ctx.check(arrived, "%s should reach the cargo hall by running and jumping (got to x %.0f)" % [sister.name, sister.global_position.x])
		ctx.check(sister.get_health().health == sister.get_health().max_health, "%s should not fall in on the way" % sister.name)


func test_the_door_clears_the_stage_once(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var counts: Array[int] = [0, 0]
	level.cleared.connect(func() -> void: counts[0] += 1)
	level.finished.connect(func() -> void: counts[1] += 1)
	level.finish_delay = 0.4
	var gigi: Sister = level.get_node("Gigi")
	ctx.check(not level.get_node("ClearBanner").visible, "No banner before the door")
	gigi.global_position = Vector2(3572, 184)
	await ctx.tap_key(KEY_D, 20)
	ctx.check(counts[0] == 1 and level.get_node("ClearBanner").visible, "Walking in should show Stage clear")
	ctx.check(gigi.get_hurtbox().is_invulnerable(), "Nothing should hurt her once it's won")
	await ctx.tap_key(KEY_A, 20)
	await ctx.tap_key(KEY_D, 20)
	await ctx.physics_frames(10)
	ctx.check(counts == ([1, 1] as Array[int]), "It should clear and finish once, even if she walks back through (%s)" % [counts])


func test_the_water_returns_her_to_the_checkpoint(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var gigi: Sister = level.get_node("Gigi")
	var checkpoint: Checkpoint = level.get_node("CheckpointDock")
	gigi.global_position = checkpoint.get_respawn_position()
	await ctx.physics_frames(5)
	ctx.check(checkpoint.is_lit(), "Touching the checkpoint should light it")
	gigi.global_position = Vector2(800, 200)  # Over the last gap.
	for i in 90:
		await ctx.physics_frames(1)
		if gigi.get_health().health < gigi.get_health().max_health:
			break
	ctx.check(gigi.get_health().health == gigi.get_health().max_health - 1, "Falling in should cost 1 health")
	ctx.check(absf(gigi.global_position.x - checkpoint.global_position.x) < 10.0, "and put her back at the checkpoint")


func test_everything_stands_on_the_dock(ctx: TestContext) -> void:
	var level: Node = ctx.load_room(LEVEL)
	var swoop_homes: Dictionary[SwoopBot, Vector2] = {}
	for swoop in level.get_children().filter(func(n: Node) -> bool: return n is SwoopBot):
		swoop_homes[swoop] = swoop.position  # Before it starts to drift.
	await ctx.physics_frames(30)
	ctx.check((level.get_node("Gigi") as Sister).is_on_floor(), "She should start on the dock")
	for name in ["CheckpointDock", "CheckpointCraneYard", "CheckpointRooftops", "CheckpointPier", "StageDoor"]:
		var at: Vector2 = level.get_node(name).global_position
		ctx.check(_is_solid(level, at + Vector2(0, -2), at + Vector2(0, 2)), "%s should stand on the ground" % name)
		ctx.check(not _is_solid(level, at + Vector2(0, -24), at + Vector2(0, -3)), "%s should not be inside a wall" % name)
	# A swoop bot only dives at a sister within its range: that has to be solid
	# dock, never a jump over water.
	for swoop in swoop_homes:
		for offset in range(int(-swoop.guard_range), int(swoop.guard_range) + 1, 4):
			var from := swoop_homes[swoop] + Vector2(offset, 20)
			ctx.check(_is_solid(level, from, from + Vector2(0, 80)), "%s should guard solid ground only (x %.0f)" % [swoop.name, from.x])
	for turret in level.get_children().filter(func(n: Node) -> bool: return n is TurretBot):
		ctx.check(turret.is_on_floor(), "%s should stand on something" % turret.name)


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


func test_lucy_can_swing_up_to_the_crane(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	level.get_node("TurretBotHigh").queue_free()
	var lucy: Sister = await _place(ctx, level, 2, Vector2(1424, 170))
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	ctx.press_key(KEY_D)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(16)
	ctx.press_key(KEY_L)
	await ctx.physics_frames(2)
	ctx.check(grapple.is_attached() and grapple.get_anchor() == level.get_node("GrapplePointCrane").global_position, "The rope should catch the crane's point from the tank")
	var landed: bool = false
	for i in 150:
		await ctx.physics_frames(1)
		if grapple.is_attached() and lucy.velocity.x > 60.0 and lucy.velocity.y < -20.0 and lucy.global_position.x > grapple.get_anchor().x + 36.0:
			ctx.release_key(KEY_L)
		if not grapple.is_attached() and lucy.is_on_floor():
			landed = true
			break
	ctx.check(landed and lucy.global_position.y < 100.0 and lucy.global_position.x > 1528.0, "Swinging and letting go should land her on the crane (she is at %s)" % lucy.global_position)


func test_evie_can_hit_the_high_turret_at_an_angle(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var turret: TurretBot = level.get_node("TurretBotHigh")
	level.get_node("PatrolBotRooftops").queue_free()
	await _place(ctx, level, 1, Vector2(1810, 138))
	await ctx.tap_key(KEY_A)
	await ctx.physics_frames(10)
	ctx.press_key(KEY_W)
	ctx.press_key(KEY_A)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(30)
	ctx.check(turret.get_health().health < turret.get_health().max_health, "A diagonal star from the rooftop should hit the turret above")


func test_gigi_can_clear_the_high_bot_and_take_its_heart(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	level.get_node("TurretBotRooftops").queue_free()
	var bot: SwoopBot = level.get_node("SwoopBotRooftops")
	bot.guard_range = 0.0  # This is about her reach, not dodging.
	bot.drift_speed = 0.0
	bot.drop_chance = 0.0
	var heart: Node = level.get_node("HealthPickupHigh")
	var gigi: Sister = await _place(ctx, level, 0, Vector2(1948, 170))
	gigi.get_health().take_damage(1)
	ctx.press_key(KEY_W)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(40)
	ctx.check(not is_instance_valid(bot), "One rising slash from the rooftop should destroy it")
	ctx.check(not is_instance_valid(heart) and gigi.get_health().health == gigi.get_health().max_health, "and carry her up to the heart")


func test_the_layers_fill_the_screen_and_scroll_apart(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var camera: ShakeCamera = level.get_node("Camera2D")
	var room: CameraRoom = level.get_node("RoomCamera/Harbor")
	var previous: float = 0.0
	for layer: Parallax2D in level.get_node("Background").get_children():
		var scroll: float = layer.scroll_scale.x
		ctx.check(scroll > previous and scroll < 1.0, "%s should scroll slower than nearer layers" % layer.name)
		previous = scroll
		# See test_magic_cliffs.gd: a layer may sit up to one width left.
		var copies_right: int = layer.repeat_times - layer.repeat_times / 2 + 1
		ctx.check((copies_right - 1) * layer.repeat_size.x >= 480.0 + camera.max_offset.x, "%s should reach the right edge" % layer.name)
	var sky: Sprite2D = level.get_node("Background/Sky/Texture")
	ctx.check(sky.position.y <= camera.limit_top - camera.max_offset.y, "The sky should cover the top edge during a shake")
	ctx.check(sky.position.y + sky.texture.get_height() >= level.get_node("Background/Sea/Texture").position.y, "and meet the sea")
	ctx.check(room.camera_right - room.camera_left >= 480 and camera.limit_bottom - camera.limit_top == 270, "The room should be at least a screen")


func test_the_front_water_moves_and_has_no_gaps(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var water: TileMapLayer = level.get_node("WaterFront")
	ctx.check(not water.collision_enabled and water.z_index > 0, "She should sink behind the water, not land on it")
	for x in 227:
		var cell := Vector2i(x, 16)
		var source := water.tile_set.get_source(water.get_cell_source_id(cell)) as TileSetAtlasSource
		var frames: int = source.get_tile_animation_frames_count(water.get_cell_atlas_coords(cell)) if source else 0
		ctx.check(frames == 3, "The water at column %d should be animated" % x)
