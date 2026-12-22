extends RefCounted
## Magic Cliffs: a horizontal scrolling section with parallax layers.

const LEVEL: String = "res://scenes/levels/magic_cliffs.tscn"


func test_sister_lands_at_spawn(ctx: TestContext) -> void:
	var level: Node = ctx.load_room(LEVEL)
	var gigi: Sister = level.get_node("Gigi")
	await ctx.physics_frames(40)
	ctx.check(gigi.is_on_floor(), "Gigi should land on the ground near the spawn point")
	ctx.check(gigi.global_position.y < 240.0, "Gigi should be standing in the stage, y=%.0f" % gigi.global_position.y)


func test_camera_scrolls_and_layers_move_at_different_speeds(ctx: TestContext) -> void:
	var level: Node = ctx.load_room(LEVEL)
	var gigi: Sister = level.get_node("Gigi")
	var camera: Camera2D = level.get_node("Camera2D")
	# This test is about scrolling: clear the enemies from Gigi's path.
	for node in level.get_children():
		if node is PatrolBot:
			node.queue_free()
	await ctx.physics_frames(40)
	var start_view: float = camera.get_screen_center_position().x
	var start_x: float = gigi.global_position.x
	ctx.press_key(KEY_D)
	await ctx.physics_frames(90)
	ctx.release_key(KEY_D)
	await ctx.physics_frames(2)
	ctx.check(gigi.global_position.x > start_x + 150.0, "Gigi should run well to the right, moved %.0f" % (gigi.global_position.x - start_x))
	# The camera can't scroll left of the stage, so it only starts moving once
	# Gigi passes the middle of the screen; from then on it keeps her centered.
	var view_x: float = camera.get_screen_center_position().x
	ctx.check(view_x > start_view, "The camera should scroll right with Gigi")
	ctx.check(absf(view_x - gigi.global_position.x) <= 1.0,
		"Gigi should stay centered once past mid-screen (view %.0f, Gigi %.0f)" % [view_x, gigi.global_position.x])
	ctx.check(is_equal_approx(view_x, roundf(view_x)), "The scroll position should be a whole pixel, got %.2f" % view_x)
	var previous: float = 0.0
	for layer_name in ["Sky", "Clouds", "Sea", "FarGrounds"]:
		var layer: Parallax2D = level.get_node("Background/" + layer_name)
		ctx.check(layer.scroll_scale.x > previous and layer.scroll_scale.x < 1.0,
			"%s should scroll slower than nearer layers and the level" % layer_name)
		previous = layer.scroll_scale.x


func test_camera_follows_swapped_sister(ctx: TestContext) -> void:
	var level: Node = ctx.load_room(LEVEL)
	var camera: Camera2D = level.get_node("Camera2D")
	await ctx.physics_frames(40)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(60)
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(30)
	ctx.release_key(KEY_D)
	await ctx.physics_frames(2)
	var evie: Sister = level.get_node("Evie")
	ctx.check(evie.visible, "Evie should be on stage after the swap")
	ctx.check(absf(camera.global_position.x - evie.global_position.x) <= 1.0,
		"The camera should track Evie after the swap")


func test_falling_into_a_pit_respawns(ctx: TestContext) -> void:
	var level: Node = ctx.load_room(LEVEL)
	var gigi: Sister = level.get_node("Gigi")
	var spawn: Marker2D = level.get_node("SpawnPoint")
	await ctx.physics_frames(10)
	gigi.global_position = Vector2(300, 400)
	await ctx.physics_frames(2)
	ctx.check(gigi.global_position.distance_to(spawn.global_position) < 10.0,
		"Falling out of the stage should return Gigi to the spawn point")
	ctx.check(gigi.get_health().health == gigi.get_health().max_health - 1, "A fall should cost 1 health")


## A layer that runs out shows whatever is behind it. Checked by arithmetic,
## since headless runs draw nothing: Godot draws half of repeat_times to the
## left and the rest, plus one, to the right.
func test_background_layers_always_fill_the_screen(ctx: TestContext) -> void:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(1)
	var shake: Vector2 = (level.get_node("Camera2D") as ShakeCamera).max_offset
	for layer: Parallax2D in level.get_node("Background").get_children():
		var width: int = int(layer.repeat_size.x)
		var copies_right: int = layer.repeat_times - layer.repeat_times / 2 + 1
		var gap: float = -INF
		for room: CameraRoom in [level.get_node("RoomCamera/Cliffs"), level.get_node("RoomCamera/BossRoom")]:
			for left in range(room.camera_left, room.camera_right - 480 + 1):
				var offset: float = -fposmod(left * layer.scroll_scale.x, width)
				if not layer.autoscroll.is_zero_approx():
					offset = -width  # It drifts, so any offset can come up.
				gap = maxf(gap, 480.0 + shake.x - (offset + copies_right * width))
		ctx.check(gap <= 0.0, "%s should reach the right edge everywhere (%.0f px short)" % [layer.name, gap])
	var camera: Camera2D = level.get_node("Camera2D")
	var sky: Sprite2D = level.get_node("Background/Sky/Texture")
	ctx.check(sky.position.y <= camera.limit_top - shake.y, "The sky should cover the top edge during a full shake")


func test_clouds_drift_and_the_sea_moves(ctx: TestContext) -> void:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(1)
	var clouds: Parallax2D = level.get_node("Background/Clouds")
	ctx.check(clouds.autoscroll.x < 0.0 and absf(clouds.autoscroll.x) < 20.0, "The clouds should drift slowly (%.0f px/s)" % clouds.autoscroll.x)
	var water := level.get_node("Background/Sea/Texture").material as ShaderMaterial
	ctx.check(water != null and water.shader.resource_path.ends_with("water.gdshader"), "The sea should use the water shader")
