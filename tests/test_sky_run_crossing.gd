extends RefCounted
## Crossing Neon City's sky run with real key presses (see SkyPilot).


func _is_whole(sister: Sister) -> bool:
	return sister.get_health().health == sister.get_health().max_health


func test_each_sister_can_cross_leg_1(ctx: TestContext) -> void:
	await _cross(ctx, 1)


func test_each_sister_can_cross_leg_2(ctx: TestContext) -> void:
	await _cross(ctx, 2)


func _cross(ctx: TestContext, number: int) -> void:
	for swaps in 3:
		var pilot: SkyPilot = await SkyPilot.enter(ctx, number, swaps)
		var run: SkyRun = pilot.leg(number)
		ctx.check(not run.is_running(), "Nothing should start before she walks in")
		var arrived: bool = await pilot.run_to(run.finish_x, 25.0)
		await ctx.physics_frames(2)
		var name: String = pilot.who().name
		ctx.check(arrived and run.has_escaped(), "%s should get across (at %s)" % [name, pilot.who().global_position])
		ctx.check(_is_whole(pilot.who()), "%s should not be hurt on the way" % name)
		print("     leg %d, %s: %.1f s, at least %.1f s in hand" % [number, name, run.get_elapsed(), pilot.least_spare])
		await ctx.physics_frames(150)
		ctx.check((pilot.level.get_node("Camera2D") as Camera2D).limit_left == int(run.last_left), "The screen should settle on the far side (%d)" % (pilot.level.get_node("Camera2D") as Camera2D).limit_left)
		ctx.check(run.exit_gate.is_closed(), "and the way back should be shut")


## Every hop has to work wherever the vehicles are in their sway.
func test_leg_1_can_be_crossed_at_other_moments(ctx: TestContext) -> void:
	await _cross_waiting(ctx, 1)


func test_leg_2_can_be_crossed_at_other_moments(ctx: TestContext) -> void:
	await _cross_waiting(ctx, 2)


func _cross_waiting(ctx: TestContext, number: int) -> void:
	for wait: float in [0.35, 1.05]:
		var pilot: SkyPilot = await SkyPilot.enter(ctx, number)
		var run: SkyRun = pilot.leg(number)
		run.speed = 1.0  # This is about the jumps, not the clock.
		var falls: Array[int] = [0]
		pilot.who().get_health().damaged.connect(func(_amount: int, _left: int) -> void: falls[0] += 1)
		var arrived: bool = await pilot.run_to(run.finish_x, 25.0, true, wait)
		ctx.check(arrived and falls[0] == 0, "With %.2f s at each edge she should make every hop (%d falls, at %s)" % [wait, falls[0], pilot.who().global_position])
