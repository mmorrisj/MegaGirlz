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
	var hand: Vector2 = lucy.global_position + Vector2(grapple.hand_offset.x * lucy.facing, grapple.hand_offset.y)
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
