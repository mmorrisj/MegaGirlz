extends RefCounted
## Lucy's room in the final stage, with real buttons: a cracked floor and a gap.


func test_lucy_smashes_the_floor_and_anyone_can_climb_back(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(2944, 112))
	var panel: BreakablePanel = level.get_node("CrackedFloor")
	for i in 3:
		await ctx.tap_key(KEY_SPACE, 20)
		await ctx.tap_key(KEY_J)
		await ctx.physics_frames(40)
	ctx.check(panel.is_solid(), "Gigi should not break it")
	await TowerRooms.place(ctx, level, 2, Vector2(2952, 112))
	await ctx.tap_key(KEY_SPACE, 12)
	await ctx.physics_frames(3)
	await ctx.tap_key(KEY_SPACE, 6)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(70)
	ctx.check(not panel.is_solid() and TowerRooms.who(level).global_position.y > 130.0, "Lucy's smash should drop her through (at %s)" % TowerRooms.who(level).global_position)
	await TowerRooms.place(ctx, level, 1, Vector2(2936, 160))
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(16)
	ctx.press_key(KEY_A)
	await ctx.physics_frames(12)
	ctx.release_key(KEY_A)
	await ctx.physics_frames(15)
	ctx.release_key(KEY_SPACE)
	ctx.check(TowerRooms.who(level).is_on_floor() and TowerRooms.who(level).global_position.y < 96.0, "Evie should be able to climb back to the repair post (at %s)" % TowerRooms.who(level).global_position)


func test_lucy_ropes_across_the_gap(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 2, Vector2(3000, 208))
	var lucy: Sister = TowerRooms.who(level)
	var grapple: GrappleAbility = lucy.get_node("Grapple")
	ctx.press_key(KEY_D)
	await ctx.physics_frames(12)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(18)
	ctx.press_key(KEY_L)
	await ctx.physics_frames(2)
	ctx.check(grapple.is_attached(), "The rope should catch the point from the edge (at %s)" % lucy.global_position)
	for i in 240:
		await ctx.physics_frames(1)
		if grapple.is_attached() and lucy.velocity.x > 60.0 and lucy.velocity.y < -20.0 and lucy.global_position.x > grapple.get_anchor().x + 30.0:
			ctx.release_key(KEY_L)
		if lucy.is_on_floor():
			break
	ctx.release_key(KEY_L)
	ctx.release_key(KEY_SPACE)
	ctx.release_key(KEY_D)
	ctx.check(lucy.is_on_floor() and lucy.global_position.x > 3240.0, "and swing her over (at %s)" % lucy.global_position)


func test_no_jump_dash_or_double_jump_crosses_the_gap(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(3000, 208))
	for index in 3:
		for wait in TowerRooms.TRY_FRAMES:
			await TowerRooms.place(ctx, level, index, Vector2(3000, 208))
			var sister: Sister = TowerRooms.who(level)
			ctx.press_key(KEY_D)
			while sister.global_position.x < 3041.0:  # the last moment to jump
				await ctx.physics_frames(1)
			ctx.press_key(KEY_SPACE)
			await ctx.physics_frames(wait)
			if index == 2:
				ctx.release_key(KEY_SPACE)
				await ctx.physics_frames(1)
				ctx.press_key(KEY_SPACE)
			else:
				await ctx.tap_key(KEY_L)
			var farthest: float = 0.0
			for i in 70:
				await ctx.physics_frames(1)
				if sister.global_position.y < 195.0 and level.get_node("RoomCamera").current_room.name == "LucyRoom":
					farthest = maxf(farthest, sister.global_position.x)
			ctx.release_key(KEY_SPACE)
			ctx.release_key(KEY_D)
			ctx.check(farthest < 3236.0, "%s should fall short (x %.0f, move at frame %d)" % [sister.name, farthest, wait])
