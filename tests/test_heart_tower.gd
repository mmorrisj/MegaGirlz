extends RefCounted
## The final stage. The tower's lobby and the door that
## ends it for now. See test_ability_rooms.gd for the rooms between them.

const LEVEL: String = "res://scenes/levels/heart_tower.tscn"


func _load(ctx: TestContext) -> Node:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	return level


func _is_solid(level: Node2D, from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)  # world
	return not level.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _is_bot(node: Node) -> bool:
	return node is PatrolBot or node is TurretBot or node is SwoopBot


## Runs right, jumping at walls and at the edges of pits.
func _run_right(ctx: TestContext, level: Node, sister: Sister, done: Callable, frames: int) -> void:
	var jump_left: int = 0
	ctx.press_key(KEY_D)
	for i in frames:
		await ctx.physics_frames(1)
		if done.call():
			break
		var at: Vector2 = sister.global_position
		if jump_left > 0:
			jump_left -= 1
			if jump_left == 0:
				ctx.release_key(KEY_SPACE)
		elif sister.is_on_floor() and (_is_solid(level, at + Vector2(0, 14), at + Vector2(26, 14)) \
				or not _is_solid(level, at + Vector2(14, 0), at + Vector2(14, 60))):
			ctx.press_key(KEY_SPACE)
			jump_left = 26
	if jump_left > 0:
		ctx.release_key(KEY_SPACE)
	ctx.release_key(KEY_D)


func test_each_sister_can_cross_the_lobby(ctx: TestContext) -> void:
	for turns in 3:
		var level: Node = await _load(ctx)
		level.get_children().filter(_is_bot).map(func(bot: Node) -> void: bot.queue_free())
		for i in turns:
			await ctx.tap_key(KEY_E)
			await ctx.physics_frames(20)
		var sister: Sister = (level.get_node("Party") as Party).get_active()
		var rooms: RoomCamera = level.get_node("RoomCamera")
		await _run_right(ctx, level, sister, func() -> bool: return rooms.current_room.name == "GigiRoom" and not rooms.is_transitioning(), 1100)
		ctx.check(sister.global_position.x > 1870.0, "%s should reach the first room by running and jumping (got to x %.0f)" % [sister.name, sister.global_position.x])
		ctx.check((level.get_node("CheckpointLobby") as Checkpoint).is_lit(), "past the checkpoint")
		ctx.check(sister.get_health().health == sister.get_health().max_health, "without a scratch")


func test_everything_stands_on_the_ground(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	ctx.check((level.get_node("Gigi") as Sister).is_on_floor(), "She should start on the floor")
	for name in ["CheckpointLobby", "StageDoor"]:
		var at: Vector2 = level.get_node(name).global_position
		ctx.check(_is_solid(level, at + Vector2(0, -2), at + Vector2(0, 2)), "%s should stand on the floor" % name)
		ctx.check(not _is_solid(level, at + Vector2(0, -24), at + Vector2(0, -3)), "%s should not be inside a wall" % name)
	for bot in level.get_children().filter(_is_bot):
		ctx.check(bot.global_position.x > 250.0, "The start should be safe (%s)" % bot.name)
		if bot is TurretBot:
			ctx.check(bot.is_on_floor(), "%s should stand on something" % bot.name)


func test_the_pit_returns_her_to_the_repair_post(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	level.get_children().filter(_is_bot).map(func(bot: Node) -> void: bot.queue_free())
	var gigi: Sister = level.get_node("Gigi")
	var checkpoint: Checkpoint = level.get_node("CheckpointLobby")
	gigi.global_position = checkpoint.global_position + Vector2(0, -24)
	await ctx.physics_frames(10)
	gigi.global_position = Vector2(960, 200)
	await ctx.physics_frames(60)
	ctx.check(gigi.get_health().health == gigi.get_health().max_health, "The post should have repaired her after the pit (left %d)" % gigi.get_health().health)
	ctx.check(absf(gigi.global_position.x - checkpoint.global_position.x) < 8.0, "The pit should return her to the checkpoint")


func test_the_heart_on_the_gallery_is_in_reach(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	level.get_children().filter(_is_bot).map(func(bot: Node) -> void: bot.queue_free())
	var evie: Sister = level.get_node("Evie")
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(20)
	evie.get_health().take_damage(1)
	evie.global_position = Vector2(688, 184)
	await ctx.physics_frames(10)
	await ctx.tap_key(KEY_SPACE, 26)
	await ctx.physics_frames(40)
	ctx.check(evie.is_on_floor() and evie.global_position.y < 130.0, "She should land on the lower ledge (y %.0f)" % evie.global_position.y)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(4)
	await ctx.tap_key(KEY_SPACE, 26)
	await ctx.physics_frames(16)
	ctx.release_key(KEY_D)
	await ctx.physics_frames(20)
	ctx.check(evie.get_health().health == evie.get_health().max_health, "and reach the heart with the jump they share (at %s)" % evie.global_position)


func test_the_last_lobby_bot_stays_out_of_gigis_room(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var bot: PatrolBot = level.get_node("PatrolBotLifts")
	var farthest: float = 0.0
	for i in 900:
		await ctx.physics_frames(1)
		farthest = maxf(farthest, bot.global_position.x)
	ctx.check(farthest > 1600.0 and farthest < 1700.0, "It should turn back at the step (got to x %.0f)" % farthest)


func test_the_door_clears_the_stage_once(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var counts: Array[int] = [0, 0]
	level.cleared.connect(func() -> void: counts[0] += 1)
	level.finished.connect(func() -> void: counts[1] += 1)
	level.finish_delay = 0.4
	# She skips the climb here, so its screen mustn't hold her back.
	level.get_node("RisingDark").process_mode = Node.PROCESS_MODE_DISABLED
	var gigi: Sister = level.get_node("Gigi")
	ctx.check(not level.get_node("ClearBanner").visible, "No banner before the door")
	gigi.global_position = level.get_node("StageDoor").position + Vector2(-32, -24)
	await ctx.tap_key(KEY_D, 20)
	ctx.check(counts[0] == 1 and level.get_node("ClearBanner").visible, "Walking in should show Stage clear")
	ctx.check(gigi.get_hurtbox().is_invulnerable(), "Nothing should hurt her once it's won")
	await ctx.tap_key(KEY_A, 20)
	await ctx.tap_key(KEY_D, 20)
	await ctx.physics_frames(10)
	ctx.check(counts == ([1, 1] as Array[int]), "It should clear and finish once (%s)" % [counts])


func test_the_layers_fill_the_screen_and_scroll_apart(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var camera: ShakeCamera = level.get_node("Camera2D")
	var previous: float = 0.0
	for layer: Parallax2D in level.get_node("Background").get_children():
		var scroll: float = layer.scroll_scale.x
		ctx.check(scroll > previous and scroll < 1.0, "%s should scroll slower than nearer layers" % layer.name)
		previous = scroll
		# See test_magic_cliffs.gd: a layer may sit up to one width left.
		var copies_right: int = layer.repeat_times - layer.repeat_times / 2 + 1
		ctx.check((copies_right - 1) * layer.repeat_size.x >= 480.0 + camera.max_offset.x, "%s should reach the right edge" % layer.name)
	for name in ["Wall", "Columns"]:
		var picture: Sprite2D = level.get_node("Background/%s/Texture" % name)
		ctx.check(picture.position.y <= camera.limit_top - camera.max_offset.y and picture.position.y + picture.texture.get_height() >= camera.limit_bottom + camera.max_offset.y, "%s should cover the top and bottom edges during a shake" % name)
