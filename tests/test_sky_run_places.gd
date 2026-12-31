extends RefCounted
## The places in Neon City's sky run that need one sister: nobody else gets
## past them. The whole crossing is in test_sky_run_crossing.gd.


## Puts a sister down in the middle of a leg that hardly moves, so there is time
## to try things. Returns the pilot.
func _place(ctx: TestContext, number: int, index: int, at: Vector2) -> SkyPilot:
	var pilot: SkyPilot = await SkyPilot.enter(ctx, number, index)
	var run: SkyRun = pilot.leg(number)
	run.speed = 1.0
	await pilot.run_to(run.room.area_left + 30.0, 5.0)
	await ctx.physics_frames(45)
	await _put(ctx, pilot, at)
	return pilot


func _put(ctx: TestContext, pilot: SkyPilot, at: Vector2) -> void:
	pilot.who().global_position = at
	pilot.who().velocity = Vector2.ZERO
	await ctx.physics_frames(16)


## Tries to get across from the edge at `edge`: jump, then each of her moves as
## late as it can still help. Returns the furthest she lands or falls to.
func _leap(ctx: TestContext, pilot: SkyPilot, edge: float, use_after: int, jump_again: int) -> float:
	var who: Sister = pilot.who()
	ctx.press_key(KEY_D)
	for i in 90:
		if who.global_position.x >= edge - 6.0:
			break
		await ctx.physics_frames(1)
	ctx.press_key(KEY_SPACE)
	var furthest: float = 0.0
	for i in 110:
		await ctx.physics_frames(1)
		if i == use_after:
			ctx.press_key(KEY_L)
		if i == use_after + 6:
			ctx.release_key(KEY_L)
		if i == jump_again - 4:
			ctx.release_key(KEY_SPACE)
		if i == jump_again:
			ctx.press_key(KEY_SPACE)
		if who.global_position.y > -330.0 or (i > 20 and who.is_on_floor()):
			break
		furthest = who.global_position.x
	for key: Key in [KEY_D, KEY_SPACE, KEY_L]:
		ctx.release_key(key)
	return furthest


func test_only_a_slide_gets_under_the_billboard(ctx: TestContext) -> void:
	for index: int in [SkyPilot.GIGI, SkyPilot.LUCY]:
		var pilot: SkyPilot = await _place(ctx, 1, index, Vector2(3400, -384))
		var board: SlideDuct = pilot.prop(1, "FlyingTruck2/Billboard")
		for from: Vector2 in [Vector2(3400, -384), Vector2(3300, -408)]:
			for moment: int in [2, 14, 24, 34]:
				await _put(ctx, pilot, from)
				var got: float = await _leap(ctx, pilot, 3440.0 if from.x > 3380.0 else 3316.0, moment, 22 if index == SkyPilot.LUCY else 200)
				ctx.check(got < board.global_position.x and not board.is_lifted(), "%s should not pass the billboard (at %.0f)" % [pilot.who().name, got])


func test_only_a_rope_crosses_the_gaps(ctx: TestContext) -> void:
	# Lucy without her rope: her second jump alone is not enough either.
	for gap: Array in [[1, 3582.0, 3820.0, -384.0], [2, 5145.0, 5468.0, -412.0]]:
		for index in 3:
			var edge: float = gap[1]
			var pilot: SkyPilot = await _place(ctx, gap[0], index, Vector2(edge - 30.0, gap[3]))
			for moment: int in [14, 26, 38]:
				await _put(ctx, pilot, Vector2(edge - 30.0, gap[3]))
				var got: float = await _leap(ctx, pilot, edge, 200 if index == SkyPilot.LUCY else moment, moment)
				ctx.check(got < gap[2] - 8.0, "%s should not get over the gap in leg %d (to %.0f of %.0f)" % [pilot.who().name, gap[0], got, gap[2]])


func test_only_a_star_lights_the_way(ctx: TestContext) -> void:
	for index in 3:
		var pilot: SkyPilot = await _place(ctx, 2, index, Vector2(4735, -408))
		var star: StarSwitch = pilot.prop(2, "Switch")
		var first: NeonSign = pilot.prop(2, "Sign1")
		ctx.check(not first.is_lit() and not star.is_on(), "The signs should be dark at first")
		for moment: int in [14, 26, 38]:
			await _put(ctx, pilot, Vector2(4735, -408))
			var got: float = await _leap(ctx, pilot, 4763.0, moment, moment)
			ctx.check(got < 5030.0, "%s should not get past the dark signs (to %.0f)" % [pilot.who().name, got])
		ctx.check(not star.is_on(), "Nothing but a star should switch them on")
	var evie: SkyPilot = await _place(ctx, 2, SkyPilot.EVIE, Vector2(4690, -408))
	await evie.light_the_signs(0.0)
	await ctx.physics_frames(3)
	for name: String in ["Sign1", "Sign2"]:
		ctx.check((evie.prop(2, name) as NeonSign).is_lit(), "Her star should light %s" % name)
	await ctx.physics_frames(300)
	ctx.check((evie.prop(2, "Sign1") as NeonSign).is_lit(), "for good")


func test_the_switch_can_be_hit_from_anywhere_on_the_car(ctx: TestContext) -> void:
	var pilot: SkyPilot = await _place(ctx, 2, SkyPilot.EVIE, Vector2(4690, -408))
	for x in range(4672, 4762, 6):
		var hit: bool = false
		for ahead: bool in [true, false]:
			pilot.leg(2)._renew_vehicles()
			await _put(ctx, pilot, Vector2(x, -408))
			ctx.press_key(KEY_W)
			if ahead:
				ctx.press_key(KEY_D)
			await ctx.tap_key(KEY_J)
			ctx.release_key(KEY_D)
			ctx.release_key(KEY_W)
			await ctx.physics_frames(24)
			hit = hit or (pilot.prop(2, "Switch") as StarSwitch).is_on()
		ctx.check(hit, "From x %d a star up or at an angle should hit it" % x)


func test_only_a_dash_breaks_the_barriers(ctx: TestContext) -> void:
	for place: Array in [[1, "FlyingTruck3/Barrier", -372.0], [2, "FlyingTruck1/Barrier", -368.0]]:
		for index: int in [SkyPilot.EVIE, SkyPilot.LUCY]:
			var pilot: SkyPilot = await _place(ctx, place[0], index, Vector2(3850, -372) if place[0] == 1 else Vector2(5500, -370))
			var wall: EnergyBarrier = pilot.prop(place[0], place[1])
			await _leap(ctx, pilot, 0.0, 1, 24)
			await ctx.tap_key(KEY_J)
			await ctx.physics_frames(20)
			ctx.check(wall.is_solid() and pilot.who().global_position.x < wall.global_position.x, "%s should not pass the barrier in leg %d" % [pilot.who().name, place[0]])


func test_every_place_is_there_again_after_a_fall(ctx: TestContext) -> void:
	var pilot: SkyPilot = await _place(ctx, 2, SkyPilot.EVIE, Vector2(4690, -408))
	await pilot.light_the_signs(0.0)
	await _put(ctx, pilot, Vector2(4800, -300))
	await ctx.physics_frames(90)
	ctx.check(not pilot.leg(2).is_running(), "She should be back on the barge")
	ctx.check(not (pilot.prop(2, "Sign1") as NeonSign).is_lit(), "and the signs dark again")


func test_the_hearts_can_be_reached(ctx: TestContext) -> void:
	# Anyone: a full jump off the first drone.
	var pilot: SkyPilot = await _place(ctx, 2, SkyPilot.GIGI, Vector2(4595, -424))
	pilot.who().get_health().take_damage(1)
	await _put(ctx, pilot, Vector2(4600, -424))
	await _leap(ctx, pilot, 4618.0, 200, 200)
	ctx.check(pilot.who().get_health().health == pilot.who().get_health().max_health, "A full jump should reach the heart in leg 2")
	# Lucy: a swing, then her second jump.
	pilot = await _place(ctx, 1, SkyPilot.LUCY, Vector2(3540, -384))
	var lucy: Sister = pilot.who()
	lucy.get_health().take_damage(1)
	lucy.get_health().damaged.connect(func(_amount: int, _left: int) -> void: ctx.check(false, "Lucy should not fall on the way"))
	pilot.jump_after_swing = true
	await pilot.swing(1, 3582.0, ["Crane"], 40.0)
	ctx.check(lucy.get_health().health == lucy.get_health().max_health, "A swing and a second jump should reach the heart in leg 1")
	ctx.check(lucy.global_position.x > 3820.0 and lucy.is_on_floor(), "and still land on the truck (at %s)" % lucy.global_position)


func test_the_traffic_runs_with_the_run(ctx: TestContext) -> void:
	var pilot: SkyPilot = await SkyPilot.enter(ctx, 1)
	var traffic: SkyTraffic = pilot.level.get_node("Background/SkyTraffic")
	var bikes: Array[int] = [0]
	traffic.passed.connect(func() -> void: bikes[0] += 1)
	var buildings: Parallax2D = pilot.level.get_node("Background/Buildings")
	var before: float = buildings.scroll_offset.x
	await ctx.physics_frames(60)
	ctx.check(not traffic.is_on() and buildings.scroll_offset.x == before, "It should be calm before the run")
	await pilot.run_to(3000.0, 8.0)
	var alarms: Array[int] = [0]
	pilot.leg(1).warned.connect(func() -> void: alarms[0] += 1)
	await ctx.physics_frames(120)
	ctx.check(traffic.is_on() and traffic.get_rush() > 0.9 and buildings.scroll_offset.x != before, "The buildings should rush by")
	ctx.check(bikes[0] >= 1, "and bikes pass")
	for i in 200:
		await ctx.physics_frames(1)
		if not pilot.leg(1).is_running():
			break
	ctx.check(alarms[0] == 1, "The edge should warn her once before it catches her (%d)" % alarms[0])
	await ctx.physics_frames(100)
	ctx.check(not traffic.is_on() and traffic.get_rush() == 0.0, "Caught, it should be calm again")
