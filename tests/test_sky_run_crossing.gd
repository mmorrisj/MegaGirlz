extends RefCounted
## Crossing Neon City's sky run with real key presses (see SkyPilot).


func _is_whole(sister: Sister) -> bool:
	return sister.get_health().health == sister.get_health().max_health


func test_the_team_can_cross_leg_1(ctx: TestContext) -> void:
	await _cross(ctx, 1)


func test_the_team_can_cross_leg_2(ctx: TestContext) -> void:
	await _cross(ctx, 2)


## Whoever walks in.
func _cross(ctx: TestContext, number: int) -> void:
	for swaps in 3:
		var pilot: SkyPilot = await SkyPilot.enter(ctx, number, swaps)
		var run: SkyRun = pilot.leg(number)
		ctx.check(not run.is_running(), "Nothing should start before she walks in")
		var name: String = pilot.who().name
		var arrived: bool = await pilot.cross(number)
		await ctx.physics_frames(2)
		ctx.check(arrived and run.has_escaped(), "Starting with %s, they should get across (at %s)" % [name, pilot.who().global_position])
		ctx.check(pilot.party.members.all(_is_whole), "and nobody should be hurt on the way")
		print("     leg %d, %s first: %.1f s, at least %.1f s in hand" % [number, name, run.get_elapsed(), pilot.least_spare])
		await ctx.physics_frames(150)
		var camera: Camera2D = pilot.level.get_node("Camera2D")
		ctx.check(camera.limit_left == int(run.last_left), "The screen should settle on the far side (%d)" % camera.limit_left)
		ctx.check(run.exit_gate.is_closed(), "and the way back should be shut")


## Every hop has to work wherever the vehicles are in their sway, and every
## swing wherever she lets go.
func test_leg_1_can_be_crossed_at_other_moments(ctx: TestContext) -> void:
	await _cross_otherwise(ctx, 1)


func test_leg_2_can_be_crossed_at_other_moments(ctx: TestContext) -> void:
	await _cross_otherwise(ctx, 2)


func _cross_otherwise(ctx: TestContext, number: int) -> void:
	for way: Array in [[0.35, 5.0], [1.05, 45.0]]:
		var pilot: SkyPilot = await SkyPilot.enter(ctx, number)
		pilot.leg(number).speed = 1.0  # This is about the jumps, not the clock.
		pilot.let_go = way[1]
		var arrived: bool = await pilot.cross(number, way[0])
		ctx.check(arrived and pilot.party.members.all(_is_whole), "Waiting %.2f s at each edge and letting go %d px past a crane, they should make it (at %s)" % [way[0], way[1], pilot.who().global_position])
