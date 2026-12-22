extends RefCounted
## Grapple points in Magic Cliffs and Lucy's grapple hint.

const LEVEL: String = "res://scenes/levels/magic_cliffs.tscn"


## Floor height under x in the level, or NAN over a pit.
func _floor_y(level: Node2D, x: float) -> float:
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, -40), Vector2(x, 400), 1)
	var hit: Dictionary = level.get_world_2d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN


## Lucy on stage, untouchable, standing on the nearest floor left of x.
func _lucy_left_of(ctx: TestContext, level: Node2D, x: float) -> Sister:
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_Q)
	await ctx.physics_frames(10)
	var lucy: Sister = level.get_node("Lucy")
	lucy.get_hurtbox().make_invulnerable(100.0)
	var stand_x: float = x - 30.0
	while is_nan(_floor_y(level, stand_x)):
		stand_x -= 8.0
	lucy.global_position = Vector2(stand_x, _floor_y(level, stand_x) - 24.0)
	await ctx.physics_frames(15)
	return lucy


func test_every_point_in_magic_cliffs_can_be_caught(ctx: TestContext) -> void:
	var probe: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(1)
	var names: Array[String] = []
	for node in probe.get_children():
		if node is GrapplePoint:
			names.append(node.name)
	ctx.check(names.size() >= 5, "Magic Cliffs should have at least 5 grapple points (has %d)" % names.size())
	for point_name in names:
		var level: Node2D = ctx.load_room(LEVEL)
		await ctx.physics_frames(1)
		var point: GrapplePoint = level.get_node(point_name)
		var lucy: Sister = await _lucy_left_of(ctx, level, point.global_position.x)
		var grapple: GrappleAbility = lucy.get_node("Grapple")
		ctx.press_key(KEY_SPACE)
		await ctx.physics_frames(10)
		ctx.press_key(KEY_L)
		await ctx.physics_frames(3)
		ctx.check(grapple.is_attached() and grapple.get_anchor() == point.global_position,
			"Jumping and grabbing next to %s should catch it" % point_name)
		ctx.release_key(KEY_L)
		ctx.release_key(KEY_SPACE)
		await ctx.physics_frames(2)


func test_hint_shows_until_she_grapples(ctx: TestContext) -> void:
	GrappleHint.learned = false
	var room: Node2D = ctx.load_room()
	var lucy: Sister = await _lucy_left_of(ctx, room, 86.0)
	var hint: GrappleHint = lucy.get_node("GrappleHint")
	ctx.check(not hint.visible, "No hint on the ground, out of reach")
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(10)
	ctx.check(hint.visible, "With a point in reach, the hint should show")
	ctx.check(hint.get_node("Label").text == "HOLD SHIFT TO GRAPPLE", "On the keyboard it should name Shift")
	ctx.press_key(KEY_L)
	await ctx.physics_frames(3)
	ctx.check(lucy.get_node("Grapple").is_attached() and not hint.visible, "Catching the point should hide the hint")
	ctx.check(GrappleHint.learned, "Once she grapples, the lesson is learned")
	ctx.release_key(KEY_L)
	ctx.release_key(KEY_SPACE)
	await ctx.physics_frames(60)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(10)
	ctx.check(not hint.visible, "After that the hint should not come back")
	ctx.release_key(KEY_SPACE)


func test_hint_names_the_controller_button(ctx: TestContext) -> void:
	GrappleHint.learned = false
	var joypads: Array[int] = [0]
	PlayerManager.bind_player_one(joypads)
	var room: Node2D = ctx.load_room()
	var lucy: Sister = await _lucy_left_of(ctx, room, 86.0)
	var hint: GrappleHint = lucy.get_node("GrappleHint")
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(10)
	ctx.check(hint.visible and hint.get_node("Label").text == "HOLD B TO GRAPPLE", "With a controller it should name B")
	ctx.release_key(KEY_SPACE)
	PlayerManager.bind_player_one(Input.get_connected_joypads())
	GrappleHint.learned = false


## Points must stand out: dark outline, a ring big enough to notice, and
## never the pale sky behind them.
func test_points_are_drawn_to_stand_out(ctx: TestContext) -> void:
	var size: int = GrapplePoint.MEDALLION.size()
	ctx.check(size >= 11 and size % 2 == 1, "The medallion should be at least 11 px, with a center pixel")
	for row: String in GrapplePoint.MEDALLION:
		ctx.check(row.length() == size, "The medallion should be square: '%s'" % row)
	for i in size:
		for edge: String in [GrapplePoint.MEDALLION[0][i], GrapplePoint.MEDALLION[-1][i], GrapplePoint.MEDALLION[i][0], GrapplePoint.MEDALLION[i][-1]]:
			ctx.check(edge in [".", "O"], "Its edge should be outline")
	var point: GrapplePoint = load("res://scenes/props/grapple_point.tscn").instantiate()
	ctx.check(point.outline_color.get_luminance() < 0.15, "The outline should be dark")
	ctx.check(point.pulse_speed > point.idle_pulse_speed, "It should pulse faster while Lucy can catch it")
	point.free()
