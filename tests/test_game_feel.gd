extends RefCounted
## Game-feel effects react to the sister's signals.


func test_jump_and_land_squash(ctx: TestContext) -> void:
	var gigi: Sister = ctx.load_room().get_node("Gigi")
	var pivot: Node2D = gigi.get_node("SquashPivot")
	await ctx.physics_frames(40)
	ctx.check(pivot.scale.is_equal_approx(Vector2.ONE), "Pivot should rest at scale 1")
	# An array, not a plain local: lambdas capture locals by value.
	var landed_scales: Array[Vector2] = []
	gigi.landed.connect(func(_speed: float) -> void: landed_scales.append(pivot.scale))
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(2)
	ctx.check(pivot.scale.y > 1.05 and pivot.scale.x < 0.95, "Jump should stretch, got %s" % pivot.scale)
	for i in 80:
		await ctx.physics_frames(1)
		if not landed_scales.is_empty():
			break
	ctx.release_key(KEY_SPACE)
	ctx.check(landed_scales.size() == 1, "Jump should end in exactly one landing")
	if landed_scales.size() == 1:
		ctx.check(landed_scales[0].y < 0.95 and landed_scales[0].x > 1.05,
			"Landing should squash, got %s" % landed_scales[0])
	await ctx.physics_frames(30)
	ctx.check(pivot.scale.is_equal_approx(Vector2.ONE), "Squash should recover to scale 1")




func test_impact_sparks_and_shake(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var camera: ShakeCamera = room.get_node("Camera2D")
	var shakes := ShakeSpy.new()
	room.add_child(shakes)
	await ctx.physics_frames(30)
	# The arm-cannon shot is kept for a future ranged ability; fire one directly
	# at the crates on the right.
	var shot: Projectile = load("res://scenes/projectiles/buster_shot.tscn").instantiate()
	room.add_child(shot)
	shot.global_position = Vector2(300, 224)
	var saw_spark: bool = false
	for i in 90:
		await ctx.physics_frames(1)
		saw_spark = saw_spark or _has_sparks(room)
	ctx.check(saw_spark, "A wall hit should spawn sparks")
	ctx.check(shakes.get_hardest() > 0.0 and shakes.get_hardest() <= 0.5, "Impact should shake lightly (%.2f)" % shakes.get_hardest())
	ctx.check(camera.offset == Vector2.ZERO, "Camera should settle after shaking")
	ctx.check(not _has_sparks(room), "Sparks should free themselves")


func test_shake_uses_whole_pixels(ctx: TestContext) -> void:
	var camera: ShakeCamera = ctx.load_room().get_node("Camera2D")
	# The shake's direction is random; a draw near (0, 0) rounds to no move
	# at all (about 1 run in 170), so fix the draw.
	seed(1)
	camera.add_trauma(1.0)
	# Step the camera directly: a slow machine may draw no frame in one tick.
	camera._process(1.0 / 60.0)
	ctx.check(camera.offset != Vector2.ZERO, "Full trauma should move the camera")
	ctx.check(camera.offset == camera.offset.round(), "Shake offset should be whole pixels")


func _has_sparks(node: Node) -> bool:
	return node.get_children().any(func(child: Node) -> bool: return child is CPUParticles2D)


func test_sparks_start_where_they_are_placed(ctx: TestContext) -> void:
	# Spawners add a spark and then set its position. A one-shot burst that
	# starts emitting on entering the tree is released at the origin instead,
	# off-screen, so the spark must wait until the end of the frame.
	var room: Node = ctx.load_room()
	await ctx.physics_frames(2)
	var spark: CPUParticles2D = load("res://scenes/vfx/impact_spark.tscn").instantiate()
	room.add_child(spark)
	ctx.check(not spark.emitting, "The spark should not emit before it is positioned")
	spark.global_position = Vector2(240, 120)
	await ctx.physics_frames(1)
	ctx.check(is_instance_valid(spark) and spark.emitting, "The spark should start emitting once positioned")


func test_levels_have_hdr_glow(ctx: TestContext) -> void:
	for path in ["res://scenes/levels/test_room.tscn", "res://scenes/levels/magic_cliffs.tscn", "res://scenes/levels/sunset_harbor.tscn", "res://scenes/levels/neon_city.tscn"]:
		var level: Node = load(path).instantiate()
		var env_node: WorldEnvironment = level.get_node_or_null("WorldEnvironment")
		ctx.check(env_node != null and env_node.environment.glow_enabled, "%s should have HDR glow" % path.get_file())
		if env_node:
			ctx.check(env_node.environment.background_mode == Environment.BG_CANVAS,
				"%s glow should use the canvas background mode" % path.get_file())
		level.free()
	ctx.check(ProjectSettings.get_setting("rendering/viewport/hdr_2d"), "HDR 2D must stay on for glow")
	await ctx.physics_frames(1)


func test_shuriken_glow_in_the_throwers_color(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(15)
	var evie: Sister = room.get_node("Evie")
	await ctx.tap_key(KEY_X)
	var star: Projectile = null
	for child in room.get_children():
		if child is Projectile:
			star = child
	ctx.check(star != null, "Evie should throw a star")
	if star == null:
		return
	var light: PointLight2D = star.get_node("Light")
	ctx.check(light.color.is_equal_approx(evie.signature_color), "The star's light should be Evie's color")
	ctx.check(star.modulate.r > 1.0 or star.modulate.g > 1.0 or star.modulate.b > 1.0, "The star should be bright enough to glow")


func test_slash_glow_layer_follows_the_body_and_skips_the_hurt_frame(ctx: TestContext) -> void:
	var gigi: Sister = ctx.load_room().get_node("Gigi")
	var sprite: AnimatedSprite2D = gigi.get_node("SquashPivot/Visual/Sprite")
	var glow: SpriteOverlay = gigi.get_node("SquashPivot/Visual/SlashGlow")
	ctx.check(glow.self_modulate.r > 1.0, "The slash layer should be bright enough to glow")
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_X)
	await ctx.physics_frames(15)
	ctx.check(glow.animation == sprite.animation and glow.frame == sprite.frame, "The slash layer should match the body frame")
	# The hurt frame has white teeth in the slash color: the layer must be empty there.
	var hurt: Texture2D = glow.sprite_frames.get_frame_texture(&"hurt", 0)
	ctx.check(hurt.get_image().is_invisible(), "The slash layer should have nothing in the hurt frame")
