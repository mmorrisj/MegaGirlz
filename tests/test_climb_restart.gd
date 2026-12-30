extends RefCounted
## Being caught by the rising dark, and what stops its clock.

## Just before the repair post, so she touches it on her way in.
const START: Vector2 = Vector2(3640, 208)


func _start(ctx: TestContext) -> ClimbPilot:
	var level: Node = await TowerRooms.enter(ctx, 0, START)
	var pilot := ClimbPilot.new(ctx, level)
	await pilot.walk_to(3800)
	await ctx.physics_frames(60)
	return pilot


func _dark(pilot: ClimbPilot) -> RisingDark:
	return pilot.level.get_node("RisingDark")


## Lets the dark come until it has her.
func _get_caught(ctx: TestContext, pilot: ClimbPilot) -> void:
	for i in 1500:
		if not _dark(pilot).is_climbing():
			break
		await ctx.physics_frames(1)
	await ctx.physics_frames(30)


func test_caught_starts_it_over_with_everything_closed(ctx: TestContext) -> void:
	var pilot: ClimbPilot = await _start(ctx)
	var dark: RisingDark = _dark(pilot)
	var party: Party = pilot.level.get_node("Party")
	await pilot.climb(2)
	ctx.check((pilot.prop("Duct") as SlideDuct).is_lifted(), "The shutter should be up by now")
	ctx.check(not (pilot.prop("Hatch") as BreakablePanel).is_solid(), "The hatch should be broken by now")
	var hits: Array[int] = [0]
	for sister in party.members:
		sister.get_health().damaged.connect(func(_amount: int, _left: int) -> void: hits[0] += 1)
	await _get_caught(ctx, pilot)
	ctx.check(hits[0] == 1, "Being caught should cost 1 health, once (%d)" % hits[0])
	ctx.check(pilot.who().global_position.distance_to(party.respawn_point) < 40.0, "She should be back at the post (at %s)" % pilot.who().global_position)
	for sister in party.members:
		ctx.check(sister.get_health().health == sister.get_health().max_health, "The post should have repaired %s" % sister.name)
	ctx.check(not dark.is_climbing() and not dark.get_node("Countdown").visible, "It should wait for her")
	ctx.check(not pilot.level.get_node("ClimbGate").is_closed(), "The way in should be open again")
	ctx.check(not (pilot.prop("Duct") as SlideDuct).is_lifted(), "The shutter should be down again")
	ctx.check((pilot.prop("Hatch") as BreakablePanel).is_solid(), "The hatch should be whole again")
	ctx.check(dark.room.camera_top == 2 and dark.room.camera_bottom == 272, "The screen should be back at the bottom")
	await pilot.walk_to(3800)
	await ctx.physics_frames(90)
	ctx.check(dark.is_climbing() and dark.get_time_left() > 45.0, "Walking in should start it afresh")
	ctx.check(await pilot.climb(1) and dark.is_climbing(), "The second try should play like the first")


func test_a_tired_team_is_not_lost_one_by_one(ctx: TestContext) -> void:
	var pilot: ClimbPilot = await _start(ctx)
	var party: Party = pilot.level.get_node("Party")
	for sister in party.members:
		sister.get_health().health = 1
	var downs: Array[int] = [0]
	party.member_down.connect(func(_sister: Sister) -> void: downs[0] += 1)
	await _get_caught(ctx, pilot)
	await ctx.physics_frames(60)
	ctx.check(downs[0] <= 1, "One catch should knock out one sister at most (%d)" % downs[0])
	for sister in party.members:
		ctx.check(not party.is_down(sister), "%s should be on her feet for the next try" % sister.name)
	ctx.check(pilot.who().global_position.distance_to(party.respawn_point) < 40.0, "She should be back at the post")


func test_pausing_stops_the_clock(ctx: TestContext) -> void:
	var pilot: ClimbPilot = await _start(ctx)
	var dark: RisingDark = _dark(pilot)
	await ctx.physics_frames(150)
	var before: float = dark.get_dark_y()
	ctx.tree.paused = true
	await ctx.physics_frames(60)
	ctx.check(dark.get_dark_y() == before, "The dark should hold still while paused")
	ctx.tree.paused = false
	await ctx.physics_frames(30)
	ctx.check(dark.get_dark_y() < before - 8.0, "It should go on afterwards")


func test_the_gate_shuts_behind_her(ctx: TestContext) -> void:
	var pilot: ClimbPilot = await _start(ctx)
	ctx.check(pilot.who().global_position.x > 3800.0, "She should be clear of the gate when it shuts")
	await pilot.walk_to(3700)
	ctx.check(pilot.who().global_position.x > 3784.0, "She can't walk back out")


func test_she_cannot_get_ahead_of_the_screen(ctx: TestContext) -> void:
	var pilot: ClimbPilot = await _start(ctx)
	var dark: RisingDark = _dark(pilot)
	pilot.who().global_position = Vector2(4180, dark.room.camera_top + 30)
	pilot.who().velocity.y = -400.0
	for i in 20:
		await ctx.physics_frames(1)
		ctx.check(pilot.who().global_position.y >= dark.room.camera_top + 5.0, "She should stay on the screen")
