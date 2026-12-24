extends RefCounted
## Sunset Harbor: the dock, its water, its layered sunset and the door that
## ends it.

const LEVEL: String = "res://scenes/levels/sunset_harbor.tscn"


func _load(ctx: TestContext) -> Node:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	return level


func _is_solid(level: Node2D, from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)  # world
	return not level.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Runs right, jumping only at edges and walls. True if the door is reached.
func _run_to_the_door(ctx: TestContext, level: Node, sister: Sister) -> bool:
	var door: StageDoor = level.get_node("StageDoor")
	var jump_left: int = 0
	ctx.press_key(KEY_D)
	for i in 900:
		await ctx.physics_frames(1)
		if door.is_used:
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
	return door.is_used


func test_each_sister_can_cross_with_the_shared_jump(ctx: TestContext) -> void:
	for turns in 3:
		var level: Node = await _load(ctx)
		for node in level.get_children():
			if node is PatrolBot or node is SwoopBot:
				node.queue_free()
		for i in turns:
			await ctx.tap_key(KEY_E)
			await ctx.physics_frames(20)
		var sister: Sister = (level.get_node("Party") as Party).get_active()
		var arrived: bool = await _run_to_the_door(ctx, level, sister)
		ctx.check(arrived, "%s should reach the door by running and jumping (got to x %.0f)" % [sister.name, sister.global_position.x])
		ctx.check(sister.get_health().health == sister.get_health().max_health, "%s should not fall in on the way" % sister.name)


func test_the_door_clears_the_stage_once(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var counts: Array[int] = [0, 0]
	level.cleared.connect(func() -> void: counts[0] += 1)
	level.finished.connect(func() -> void: counts[1] += 1)
	level.finish_delay = 0.4
	var gigi: Sister = level.get_node("Gigi")
	ctx.check(not level.get_node("ClearBanner").visible, "No banner before the door")
	gigi.global_position = Vector2(1030, 184)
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
	var level: Node = await _load(ctx)
	ctx.check((level.get_node("Gigi") as Sister).is_on_floor(), "She should start on the dock")
	for name in ["CheckpointDock", "StageDoor"]:
		var at: Vector2 = level.get_node(name).global_position
		ctx.check(_is_solid(level, at + Vector2(0, -2), at + Vector2(0, 2)), "%s should stand on the ground" % name)
		ctx.check(not _is_solid(level, at + Vector2(0, -24), at + Vector2(0, -3)), "%s should not be inside a wall" % name)
	# A swoop bot only dives at a sister within its range: that has to be solid
	# dock, never a jump over water.
	var swoop: SwoopBot = level.get_node("SwoopBotDock")
	for x in range(int(-swoop.guard_range), int(swoop.guard_range) + 1, 10):
		var from: Vector2 = Vector2(944 + x, 180)
		ctx.check(_is_solid(level, from, from + Vector2(0, 40)), "The swoop bot should guard solid ground only (x %.0f)" % from.x)


func test_the_layers_fill_the_screen_and_scroll_apart(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var camera: ShakeCamera = level.get_node("Camera2D")
	var room: CameraRoom = level.get_node("RoomCamera/Dock")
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
	for x in 70:
		var cell := Vector2i(x, 16)
		var source := water.tile_set.get_source(water.get_cell_source_id(cell)) as TileSetAtlasSource
		var frames: int = source.get_tile_animation_frames_count(water.get_cell_atlas_coords(cell)) if source else 0
		ctx.check(frames == 3, "The water at column %d should be animated" % x)
