extends RefCounted
## Evie's room in the final stage, with real buttons: two shutters and a switch.


func test_evie_gets_through_her_room(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 1, Vector2(2400, 112))
	var evie: Sister = TowerRooms.who(level)
	var duct: SlideDuct = level.get_node("DuctHigh")
	ctx.press_key(KEY_D)
	await ctx.physics_frames(30)
	ctx.check(evie.global_position.x < 2432.0 and not duct.is_lifted(), "Walking should not pass the shutter")
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(12)
	await ctx.tap_key(KEY_E)
	ctx.check(TowerRooms.who(level) == evie, "Nobody should swap in where there's no room to stand")
	for i in 60:
		await ctx.physics_frames(1)
		if duct.is_lifted():
			break
	ctx.release_key(KEY_D)
	ctx.check(duct.is_lifted() and evie.global_position.x > 2512.0, "Her slide should pass and lift it (x %.0f)" % evie.global_position.x)
	# From about nine tiles back, up and to the right.
	await TowerRooms.place(ctx, level, 1, Vector2(2586, 208))
	var star: StarSwitch = level.get_node("Switch")
	await TowerRooms.tap_with(ctx, [KEY_W, KEY_D], KEY_J)
	await ctx.physics_frames(60)
	ctx.check(star.is_on(), "A diagonal star should reach the switch")
	await ctx.physics_frames(3)
	ctx.check(not (level.get_node("SwitchGate") as ArenaGate).is_closed(), "and open the gate")
	await TowerRooms.place(ctx, level, 1, Vector2(2710, 208))
	ctx.press_key(KEY_D)
	await ctx.physics_frames(10)
	ctx.check(evie.global_position.x < 2736.0, "The low shutter should still be in the way")
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(60)
	ctx.release_key(KEY_D)
	ctx.check((level.get_node("DuctLow") as SlideDuct).is_lifted() and evie.global_position.x > 2800.0, "until she slides again (x %.0f)" % evie.global_position.x)


func test_only_a_diagonal_star_reaches_the_switch(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 1, Vector2(2560, 208))
	var star: StarSwitch = level.get_node("Switch")
	for feet: Vector2 in [Vector2(2540, 112), Vector2(2570, 208), Vector2(2700, 208), Vector2(2729, 208)]:
		await TowerRooms.place(ctx, level, 1, feet)
		for up in [false, true]:
			for wait in TowerRooms.TRY_FRAMES:
				await TowerRooms.tap_with(ctx, [KEY_D], KEY_D, 1)  # face right
				ctx.press_key(KEY_SPACE)
				await ctx.physics_frames(wait)
				if up:
					ctx.press_key(KEY_W)
				await ctx.tap_key(KEY_J)
				ctx.release_key(KEY_W)
				ctx.release_key(KEY_SPACE)
				await ctx.physics_frames(45)
				ctx.check(not star.is_on(), "Thrown %s from %s it should miss" % ["up" if up else "level", feet])
				await TowerRooms.place(ctx, level, 1, feet)


func test_there_is_room_to_aim_at_the_switch(ctx: TestContext) -> void:
	var hits: int = 0
	var level: Node = await TowerRooms.enter(ctx, 1, Vector2(2556, 208))
	var lock: AbilityLock = level.get_node("Switch/Lock")
	for x in range(2556, 2622, 6):
		await TowerRooms.place(ctx, level, 1, Vector2(x, 208))
		await TowerRooms.tap_with(ctx, [KEY_W, KEY_D], KEY_J)
		await ctx.physics_frames(45)
		hits += 1 if lock.is_open() else 0
		lock._open = false
		lock.monitorable = true
	ctx.check(hits >= 5, "She should have at least two tiles to throw from (%d spots of 6 px)" % hits)


## In her room and in the climb: the gate says whose it is, and the line ends
## at the gate and at the switch.
func test_the_gate_shows_its_switch(ctx: TestContext) -> void:
	for path: String in ["res://scenes/levels/heart_tower.tscn", "res://scenes/levels/rising_dark_obstacles.tscn"]:
		var level: Node = ctx.load_room(path)
		await ctx.physics_frames(5)
		var star: StarSwitch = level.get_node("Switch")
		var gate: ArenaGate = level.get_node("SwitchGate")
		var mark: SisterMark = gate.get_node("SwitchMark")
		ctx.check(gate.is_closed() and mark.is_visible_in_tree() and mark.who == SisterMark.Who.EVIE, "The gate should carry Evie's star")
		var line: PackedVector2Array = star.get_line()
		ctx.check(star.to_global(line[0]).distance_to(gate.global_position - Vector2(0, gate.height)) < 1.0, "The line should start at the gate")
		ctx.check(line[line.size() - 1].length() <= star.size.y / 2.0, "and end at the switch")
		star.get_node("Lock").receive_hit(1, star.global_position, &"shuriken")
		await ctx.physics_frames(3)
		ctx.check(not gate.is_closed() and not mark.is_visible_in_tree(), "Once it opens, its star should go with it")
		await ctx.reset()


## Everyone can climb back to the repair post, so nobody is stuck below when
## Evie is down.
func test_everyone_can_climb_back_to_the_post(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(2640, 208))
	for index in 3:
		await TowerRooms.place(ctx, level, index, Vector2(2640, 208))
		ctx.press_key(KEY_A)
		for i in 6:
			await ctx.tap_key(KEY_SPACE, 25)
			await ctx.physics_frames(20)
		ctx.release_key(KEY_A)
		var sister: Sister = TowerRooms.who(level)
		ctx.check(sister.global_position.y < 112.0 and sister.global_position.x < 2544.0, "%s should get back up to the post (at %s)" % [sister.name, sister.global_position])
