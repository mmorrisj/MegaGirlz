extends RefCounted
## Neon City: its streets, its look, and the door that ends it. The tower
## and the skyline have their own tests in test_neon_tower.gd and
## test_neon_skyline.gd.

const LEVEL: String = "res://scenes/levels/neon_city.tscn"


func _load(ctx: TestContext) -> Node:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	return level


func _is_solid(level: Node2D, from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)  # world
	return not level.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _on_stage(ctx: TestContext, level: Node, swaps: int) -> Sister:
	for i in swaps:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(20)
	return (level.get_node("Party") as Party).get_active()


func test_each_sister_can_cross_the_streets_with_the_shared_jump(ctx: TestContext) -> void:
	for turns in 3:
		var level: Node = await _load(ctx)
		for node in level.get_children():
			if node is PatrolBot or node is TurretBot:
				node.queue_free()
		var sister: Sister = await _on_stage(ctx, level, turns)
		var checkpoint: Checkpoint = level.get_node("CheckpointTower")
		var jump_left: int = 0
		ctx.press_key(KEY_D)
		for i in 1000:
			await ctx.physics_frames(1)
			if checkpoint.is_lit():
				break
			if jump_left > 0:
				jump_left -= 1
				if jump_left == 0:
					ctx.release_key(KEY_SPACE)
			elif sister.is_on_floor() and _is_solid(level, sister.global_position + Vector2(0, 14), sister.global_position + Vector2(26, 14)):
				ctx.press_key(KEY_SPACE)
				jump_left = 26
		if jump_left > 0:
			ctx.release_key(KEY_SPACE)
		ctx.release_key(KEY_D)
		ctx.check(checkpoint.is_lit(), "%s should reach the tower by running and jumping (got to x %.0f)" % [sister.name, sister.global_position.x])


func test_the_door_clears_the_stage_once(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var counts: Array[int] = [0, 0]
	level.cleared.connect(func() -> void: counts[0] += 1)
	level.finished.connect(func() -> void: counts[1] += 1)
	level.finish_delay = 0.4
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


func test_everything_stands_on_the_ground(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	ctx.check((level.get_node("Gigi") as Sister).is_on_floor(), "She should start on the street")
	for name in ["CheckpointStreets", "CheckpointTower", "CheckpointRoof", "CheckpointSkyline", "CheckpointArena", "StageDoor"]:
		var at: Vector2 = level.get_node(name).global_position
		ctx.check(_is_solid(level, at + Vector2(0, -2), at + Vector2(0, 2)), "%s should stand on the ground" % name)
		ctx.check(not _is_solid(level, at + Vector2(0, -24), at + Vector2(0, -3)), "%s should not be inside a wall" % name)
	for turret in level.get_children().filter(func(n: Node) -> bool: return n is TurretBot):
		ctx.check(turret.is_on_floor(), "%s should stand on something" % turret.name)
	var nearest: float = INF
	for node in level.get_children():
		if node is PatrolBot or node is TurretBot:
			nearest = minf(nearest, node.global_position.x)
	ctx.check(nearest > 250.0, "The start should be safe (first bot at x %.0f)" % nearest)


func test_awnings_can_be_jumped_up_through(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	level.get_node("PatrolBotAwnings").queue_free()
	var gigi: Sister = level.get_node("Gigi")
	gigi.global_position = Vector2(560, 186)
	await ctx.physics_frames(10)
	var street: float = gigi.global_position.y
	await ctx.tap_key(KEY_SPACE, 26)
	await ctx.physics_frames(40)
	ctx.check(gigi.is_on_floor() and gigi.global_position.y < street - 50.0, "She should land on top of the awning (y %.0f, street %.0f)" % [gigi.global_position.y, street])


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
	var sky: Sprite2D = level.get_node("Background/Sky/Texture")
	ctx.check(sky.position.y <= camera.limit_top - camera.max_offset.y, "The sky should cover the top edge during a shake")
	# It stays put as the camera climbs, and shows between the roofs up there.
	ctx.check(sky.position.y + sky.texture.get_height() >= 270.0 + camera.max_offset.y, "and the bottom edge")


func test_signs_never_flash_fast(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	for sign_node in level.get_node("Signs").get_children():
		if sign_node is AnimatedSprite2D:
			var speed: float = sign_node.sprite_frames.get_animation_speed(&"default")
			ctx.check(speed <= 3.0, "%s changes %.0f times a second, which can be harmful" % [sign_node.name, speed])
