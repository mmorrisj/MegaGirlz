extends RefCounted
## Neon City's sky run: two legs over flying vehicles while the screen moves.
## Crossing it is tested in test_sky_run_crossing.gd.


func _is_whole(sister: Sister) -> bool:
	return sister.get_health().health == sister.get_health().max_health


func _camera(pilot: SkyPilot) -> Camera2D:
	return pilot.level.get_node("Camera2D")


func test_the_whole_run_leads_to_the_boss(ctx: TestContext) -> void:
	var pilot: SkyPilot = await SkyPilot.enter(ctx, 1)
	var arrived: bool = await pilot.cross(1) and await pilot.cross(2) and await pilot.run_to(6050.0, 20.0)
	ctx.check(arrived, "She should get from the last roof to the boss (at %s)" % pilot.who().global_position)
	ctx.check(pilot.party.members.all(_is_whole), "unhurt")
	ctx.check((pilot.level.get_node("CheckpointArena") as Checkpoint).is_lit(), "past the checkpoint in front of him")


func test_standing_still_gets_her_caught(ctx: TestContext) -> void:
	for number: int in [1, 2]:
		var pilot: SkyPilot = await SkyPilot.enter(ctx, number)
		var run: SkyRun = pilot.leg(number)
		var starts: Array[int] = [0]
		pilot.leg(1).started.connect(func() -> void: starts[0] += 1)
		var at: Vector2 = pilot.who().global_position
		await pilot.run_to(run.room.area_left + 30.0, 5.0)
		await ctx.physics_frames(60)  # The screen scrolls over first.
		ctx.check(run.is_running() and run.entry_gate.is_closed(), "Walking in should start it and shut the way back")
		ctx.check(run.run_sign.visible, "RUN! should show")
		var times: Array[int] = [0]
		run.caught.connect(func() -> void: times[0] += 1)
		var old: Node = run.get_vehicles()
		for i in 300:
			await ctx.physics_frames(1)
			if times[0] > 0:
				break
		await ctx.physics_frames(40)
		ctx.check(times[0] == 1, "She should be caught once (%d)" % times[0])
		ctx.check(pilot.who().global_position.distance_to(at) < 14.0, "and be back at the post (at %s)" % pilot.who().global_position)
		ctx.check(_is_whole(pilot.who()), "which mends her")
		ctx.check(not run.is_running() and not run.entry_gate.is_closed(), "The leg should wait for her again")
		ctx.check(run.get_vehicles() != old, "with fresh vehicles")
		if number == 2:
			ctx.check(starts[0] == 0, "Leg 1 should not start again")


func test_a_fall_costs_the_leg_and_she_can_try_again(ctx: TestContext) -> void:
	var pilot: SkyPilot = await SkyPilot.enter(ctx, 2)
	var run: SkyRun = pilot.leg(2)
	await pilot.run_to(4680.0, 10.0)
	ctx.check(run.is_running(), "She should be on her way")
	var hurt: Array[int] = [0]
	pilot.who().get_health().damaged.connect(func(amount: int, _left: int) -> void: hurt[0] += amount)
	pilot.who().global_position = Vector2(4640, -340)
	for i in 120:
		await ctx.physics_frames(1)
		if not run.is_running():
			break
	await ctx.physics_frames(30)
	ctx.check(hurt[0] == 1, "A fall should cost 1 health (%d)" % hurt[0])
	ctx.check(absf(pilot.who().global_position.x - 4240.0) < 14.0, "and put her back on the barge (at %s)" % pilot.who().global_position)
	ctx.check(await pilot.cross(2), "From there she should make it")


func test_running_ahead_never_leaves_the_screen(ctx: TestContext) -> void:
	var pilot: SkyPilot = await SkyPilot.enter(ctx, 1)
	var run: SkyRun = pilot.leg(1)
	run.speed = 1.0
	var furthest: Array[float] = [0.0]
	var watch := func() -> void:
		if run.is_running():
			furthest[0] = maxf(furthest[0], pilot.who().global_position.x - _camera(pilot).limit_left)
	ctx.tree.physics_frame.connect(watch)
	var arrived: bool = await pilot.cross(1)
	ctx.tree.physics_frame.disconnect(watch)
	ctx.check(arrived, "Nothing should stop her")
	ctx.check(furthest[0] < 340.0, "The screen should keep up with her (%.0f px from its left edge)" % furthest[0])


func test_pausing_stops_the_screen(ctx: TestContext) -> void:
	var pilot: SkyPilot = await SkyPilot.enter(ctx, 1)
	var run: SkyRun = pilot.leg(1)
	await pilot.run_to(3000.0, 10.0)
	await ctx.physics_frames(30)
	ctx.tree.paused = true
	var left: int = _camera(pilot).limit_left
	var elapsed: float = run.get_elapsed()
	await ctx.physics_frames(60)
	ctx.check(_camera(pilot).limit_left == left and run.get_elapsed() == elapsed, "Nothing should move while paused")
	ctx.tree.paused = false


func test_a_knocked_out_team_starts_the_leg_over(ctx: TestContext) -> void:
	var pilot: SkyPilot = await SkyPilot.enter(ctx, 2)
	var run: SkyRun = pilot.leg(2)
	await pilot.run_to(4640.0, 10.0)
	for sister in pilot.party.members:
		sister.get_health().take_damage(sister.get_health().max_health)
	await ctx.physics_frames(90)
	ctx.check(absf(pilot.who().global_position.x - 4240.0) < 14.0, "The team should be back on the barge (at %s)" % pilot.who().global_position)
	ctx.check(pilot.party.members.all(_is_whole), "and whole")
	ctx.check(not run.is_running() and _camera(pilot).limit_left == int(pilot.leg(1).last_left), "with the screen at rest")
