extends RefCounted
## The final stage's timed climb, played for real by ClimbPilot.


func test_it_can_be_climbed_in_time(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(3740, 208))
	var dark: RisingDark = level.get_node("RisingDark")
	var pilot := ClimbPilot.new(ctx, level)
	ctx.check(not dark.is_climbing(), "Nothing should start before she walks in")
	await pilot.walk_to(3800)
	for i in 60:
		await ctx.physics_frames(1)
	ctx.check(dark.is_climbing() and level.get_node("ClimbGate").is_closed(), "Walking in should start it and shut the way back")
	var done: bool = await pilot.climb()
	ctx.check(done and not dark.is_climbing(), "She should reach the top (at %s, %.1f s left)" % [pilot.who().global_position, dark.get_time_left()])
	ctx.check(not dark.get_node("Countdown").visible, "The countdown should go once she is up")
	for sister in (level.get_node("Party") as Party).members:
		ctx.check(sister.get_health().health == sister.get_health().max_health, "%s should not have been caught" % sister.name)
	for i in pilot.spare.size():
		ctx.check(pilot.spare[i] >= 2.0, "Step %d should leave 2 s in hand (%.1f)" % [i + 1, pilot.spare[i]])
	# The screen catches up, and the way on to the last room is open.
	await ctx.physics_frames(60)
	ctx.check((level.get_node("RoomCamera") as RoomCamera).camera.limit_top == -1198, "The screen should settle on the top room")
	await pilot.walk_to(4260)
	await ctx.physics_frames(60)
	ctx.check((level.get_node("RoomCamera") as RoomCamera).current_room.name == &"HushArena", "She should walk on into the last room (at %s)" % pilot.who().global_position)
	ctx.check(dark.get_node("RisingDarkObstacles") != null and not (pilot.prop("Hatch") as BreakablePanel).is_solid(), "Going on should not start the climb over")
