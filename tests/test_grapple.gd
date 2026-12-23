extends RefCounted
## Lucy's rope: hold the ability button in mid-air to catch a GrapplePoint
## and swing; let go to fly off with the swing's momentum.

const LEFT_POINT := Vector2(96, 40)


## Lucy on stage, standing at x, with frames to settle.
func _lucy_at(ctx: TestContext, x: float) -> Sister:
	var room: Node = ctx.load_room()
	var lucy: Sister = room.get_node("Lucy")
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_Q)
	await ctx.physics_frames(15)
	lucy.global_position = Vector2(x, 220)
	await ctx.physics_frames(5)
	return lucy


## Jumps, then holds the ability button near the top of the jump.
func _jump_and_grab(ctx: TestContext) -> void:
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(16)
	ctx.press_key(KEY_L)
	await ctx.physics_frames(3)


func test_rope_catches_a_point_in_reach(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	await _jump_and_grab(ctx)
	ctx.check(grapple.is_attached(), "Holding L in mid-air near a point should catch it")
	ctx.check(grapple.get_anchor() == LEFT_POINT, "The rope should catch the nearby point")
	ctx.check(grapple.get_rope().visible, "The rope should be drawn while attached")


func test_rope_throw_pose_then_swing_pose(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	var sprite: AnimatedSprite2D = lucy.get_sprite()
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(16)
	ctx.press_key(KEY_L)
	await ctx.physics_frames(2)
	ctx.check(sprite.animation == &"rope_throw", "Catching the rope should show the throw pose, got %s" % sprite.animation)
	await ctx.physics_frames(12)
	ctx.check(sprite.animation == &"swing", "Then the swing pose should show, got %s" % sprite.animation)
	var in_hand: Vector2 = grapple.hand_offsets[sprite.frame]
	var hand: Vector2 = lucy.global_position + Vector2(in_hand.x * lucy.facing, in_hand.y)
	ctx.check(grapple.get_rope().points[0].distance_to(hand) < 1.0, "While swinging, the rope should start at her raised hand")


func test_rope_length_holds_while_swinging(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	await _jump_and_grab(ctx)
	var worst: float = 0.0
	var furthest_x: float = lucy.global_position.x
	for i in 60:
		await ctx.physics_frames(1)
		var stretch: float = lucy.global_position.distance_to(grapple.get_anchor()) - grapple.get_rope_length()
		worst = maxf(worst, stretch)
		furthest_x = maxf(furthest_x, lucy.global_position.x)
	ctx.check(worst <= 1.5, "The rope should not stretch (stretched %.1f px)" % worst)
	ctx.check(furthest_x > LEFT_POINT.x + 20.0, "She should swing past the point (reached x %.0f)" % furthest_x)


func test_letting_go_keeps_momentum(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	await _jump_and_grab(ctx)
	await ctx.physics_frames(30)  # near the bottom of the swing, moving right
	var x_before: float = lucy.global_position.x
	ctx.release_key(KEY_L)
	await ctx.physics_frames(6)
	ctx.check(not grapple.is_attached(), "Letting go of L should drop the rope")
	ctx.check(not grapple.get_rope().visible, "The rope should disappear")
	ctx.check(lucy.velocity.x > 60.0, "She should keep flying right (vx %.0f)" % lucy.velocity.x)
	ctx.check(lucy.global_position.x > x_before + 8.0, "She should carry on past where she let go")
	ctx.release_key(KEY_SPACE)


func test_no_catch_from_the_ground(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 96)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	ctx.press_key(KEY_L)
	await ctx.physics_frames(3)
	ctx.check(not grapple.is_attached(), "The rope should only fire in mid-air")
	ctx.release_key(KEY_L)


func test_no_catch_out_of_range(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	grapple.max_range = 40.0
	await _jump_and_grab(ctx)
	ctx.check(not grapple.is_attached(), "A point beyond max_range should not catch")


func test_no_catch_through_a_platform(ctx: TestContext) -> void:
	# The high point sits above the platform at x 256-336; from below, the
	# platform blocks the rope even when the point is in range.
	var lucy: Sister = await _lucy_at(ctx, 300)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	grapple.max_range = 400.0
	await _jump_and_grab(ctx)
	ctx.check(not grapple.is_attached(), "The rope should not pass through a platform")


func test_swapping_out_drops_the_rope(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	await _jump_and_grab(ctx)
	await ctx.tap_key(KEY_E)
	ctx.check(not grapple.is_attached(), "Swapping Lucy out should drop the rope")
	ctx.check(not grapple.get_rope().visible, "The rope should not stay drawn after a swap")


func test_attacks_are_swallowed_while_swinging(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	await _jump_and_grab(ctx)
	await ctx.tap_key(KEY_J)
	ctx.check(grapple.is_attached(), "Attacking should not drop the rope")
	ctx.check(not lucy.is_attacking(), "She should not slash while swinging")


func test_grabbing_the_rope_ends_a_smash(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	var double_jump: DoubleJumpAbility = lucy.get_node("DoubleJump")
	await ctx.tap_key(KEY_SPACE, 10)
	await ctx.tap_key(KEY_SPACE, 2)
	await ctx.tap_key(KEY_J)
	ctx.check(double_jump.is_smashing(), "Setup: attacking after the air jump should smash")
	ctx.press_key(KEY_L)
	await ctx.physics_frames(2)
	ctx.check(grapple.is_attached(), "The rope should catch during a smash")
	ctx.check(not double_jump.is_smashing(), "Catching the rope should end the smash")
	ctx.release_key(KEY_L)


func test_letting_go_kicks_her_upward(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	await _jump_and_grab(ctx)
	await ctx.physics_frames(30)
	var vy_before: float = lucy.velocity.y
	ctx.release_key(KEY_L)
	# The release reaches the game one physics frame later; two frames of
	# gravity add ~40 px/s, still well under the 80 px/s kick.
	await ctx.physics_frames(2)
	ctx.check(not grapple.is_attached(), "Letting go of L should drop the rope")
	ctx.check(lucy.velocity.y < vy_before - grapple.release_lift * 0.5, "Letting go should kick her upward (vy %.0f -> %.0f)" % [vy_before, lucy.velocity.y])
	ctx.release_key(KEY_SPACE)


func test_fast_swing_leaves_afterimages(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	await _jump_and_grab(ctx)
	var room: Node = lucy.get_parent()
	var seen: bool = false
	for i in 40:
		await ctx.physics_frames(1)
		seen = seen or room.get_children().any(func(n: Node) -> bool: return n is Sprite2D and n.material is ShaderMaterial)
	ctx.check(seen, "A fast swing should leave afterimages")


func test_catching_sparks_at_the_point(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	await _jump_and_grab(ctx)
	var sparks: Array = lucy.get_parent().get_children().filter(
		func(n: Node) -> bool: return n is CPUParticles2D and n.global_position.distance_to(LEFT_POINT) < 1.0)
	ctx.check(not sparks.is_empty(), "Catching the rope should spark at the grapple point")


## Magic Cliffs: from standing at start_x, jump right, grab, and let go on
## the upswing. Returns where she lands, or Vector2.INF if she never does.
func _swing_across(ctx: TestContext, start: Vector2) -> Vector2:
	var room: Node = ctx.load_room("res://scenes/levels/magic_cliffs.tscn")
	var lucy: Sister = room.get_node("Lucy")
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	await ctx.physics_frames(20)
	await ctx.tap_key(KEY_Q)
	await ctx.physics_frames(10)
	lucy.global_position = start
	await ctx.physics_frames(20)
	ctx.press_key(KEY_D)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(12)
	ctx.press_key(KEY_L)
	await ctx.physics_frames(2)
	ctx.check(grapple.is_attached(), "The rope should catch the point from a normal jump")
	var released: bool = false
	for i in 150:
		await ctx.physics_frames(1)
		var upswing: bool = lucy.velocity.x > 60.0 and lucy.velocity.y < -20.0
		if grapple.is_attached() and upswing and lucy.global_position.x > grapple.get_anchor().x:
			ctx.release_key(KEY_L)
			released = true
		if released and lucy.is_on_floor():
			ctx.release_key(KEY_D)
			ctx.release_key(KEY_SPACE)
			return lucy.global_position
	ctx.release_key(KEY_D)
	ctx.release_key(KEY_SPACE)
	ctx.release_key(KEY_L)
	return Vector2.INF


func test_magic_cliffs_rope_swings_over_the_pit(ctx: TestContext) -> void:
	# The pit is at x 856-887; solid ground resumes at x 920.
	var landing: Vector2 = await _swing_across(ctx, Vector2(836, 100))
	ctx.check(landing.x > 920.0 and landing.x < 976.0, "She should land past the pit (landed at %s)" % landing)


func test_magic_cliffs_rope_reaches_the_plateau(ctx: TestContext) -> void:
	# From the low ledge (top y 187) up onto the plateau (top y 112, x >= 1048).
	var landing: Vector2 = await _swing_across(ctx, Vector2(1012, 150))
	ctx.check(landing.x > 1048.0 and landing.y < 100.0, "She should land on the plateau (landed at %s)" % landing)


func test_point_glows_exactly_when_she_could_catch_it(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	var point: GrapplePoint = lucy.get_parent().get_node("GrapplePointLeft")
	# Wide enough to reach from the ground, so only the "in the air" rule
	# keeps it dark there.
	grapple.max_range = 400.0
	await ctx.physics_frames(2)
	ctx.check(not point.is_highlighted(), "On the ground she can't catch it, so it shouldn't glow")
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(16)
	ctx.check(point.is_highlighted(), "In the air and in reach, the point should glow")
	ctx.press_key(KEY_L)
	await ctx.physics_frames(2)
	ctx.check(not point.is_highlighted(), "Once caught, the rope shows instead of the glow")


func test_no_glow_out_of_range(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	var point: GrapplePoint = lucy.get_parent().get_node("GrapplePointLeft")
	grapple.max_range = 40.0
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(16)
	ctx.check(not point.is_highlighted(), "A point she can't reach should not glow")


func test_glow_clears_when_swapped_out(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var point: GrapplePoint = lucy.get_parent().get_node("GrapplePointLeft")
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(16)
	ctx.check(point.is_highlighted(), "Setup: the point should glow")
	await ctx.tap_key(KEY_E)
	ctx.check(not point.is_highlighted(), "Swapping Lucy out should clear the glow")


func test_swing_pose_follows_the_rope(ctx: TestContext) -> void:
	var lucy: Sister = await _lucy_at(ctx, 56)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	var sprite: AnimatedSprite2D = lucy.get_sprite()
	await _jump_and_grab(ctx)
	var poses: Array[int] = []
	for i in 90:
		await ctx.physics_frames(1)
		if sprite.animation != &"swing":
			continue
		if poses.is_empty() or poses[-1] != sprite.frame:
			poses.append(sprite.frame)
		var ahead: float = (grapple.get_anchor().x - lucy.global_position.x) * lucy.facing
		if absf(ahead) > 30.0:
			var expected: int = GrappleAbility.SwingPose.TRAILING if ahead > 0.0 else GrappleAbility.SwingPose.BEHIND
			ctx.check(sprite.frame == expected, "With the point %.0f px ahead she should show pose %d, not %d" % [ahead, expected, sprite.frame])
	ctx.check(poses.slice(0, 3) == ([0, 1, 2] as Array[int]), "She should trail, pass under, then reach back (%s)" % [poses])
	ctx.check(poses.size() <= 6, "The pose should follow the swing, not flicker (%s)" % [poses])
	ctx.check(grapple.hand_offsets.size() == sprite.sprite_frames.get_frame_count(&"swing"), "Every swing frame needs a hand position")
	ctx.release_key(KEY_L)
	ctx.release_key(KEY_SPACE)
	await ctx.physics_frames(3)
	ctx.check(sprite.is_playing(), "After letting go, animations should play again")
