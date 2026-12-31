extends RefCounted
## What is in the avalanche's shaft, one thing at a time, with the rock held
## far above.

const LEVEL: String = "res://scenes/levels/magic_cliffs.tscn"
## How long after the jump she tries her second jump, dash or slide.
const TRY_FRAMES: Array[int] = [10, 22, 34, 46]
## Each cave-in: the last column before the hole, which way, the row of the
## ledge she leaves, and the first column of the far side.
const HOLES: Array[Array] = [
	["CaveInOne", 4.3, 1, 36.0, 18.6],
	["CaveInTwo", 20.7, -1, 49.0, 4.4],
	["CaveInThree", 4.3, 1, 68.0, 20.6],
]


## A running avalanche with its rock standing still.
func _start(ctx: TestContext) -> AvalanchePilot:
	var level: Node2D = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	var pilot := AvalanchePilot.new(ctx, level)
	pilot.avalanche.speed = 0.0
	pilot.avalanche.longest_lead = 5000.0
	pilot.who().global_position = Vector2(2264, 124)
	await ctx.physics_frames(20)
	await pilot.walk_in()
	await ctx.physics_frames(90)
	return pilot


func _place(pilot: AvalanchePilot, index: int, col: float, row: float) -> void:
	await pilot.swap_to(index)
	# With the screen, or she counts as fallen out of the stage.
	pilot.avalanche._move_screen(minf(row * 16.0 - 120.0, pilot.avalanche.lowest_top))
	pilot.who().arrive_at(Vector2(AvalanchePilot.column(col), row * 16.0 - 21.0), 0.0)
	await pilot.step(8)


func _check_hole_needs_the_rope(ctx: TestContext, hole: Array) -> void:
	var pilot: AvalanchePilot = await _start(ctx)
	var side: int = hole[2]
	var key: Key = KEY_D if side == 1 else KEY_A
	(pilot.prop((hole[0] as String).replace("CaveIn", "Floor")) as CrumblingFloor).crumble(0.0)
	await ctx.physics_frames(5)
	var fell: Array[int] = [0]
	pilot.avalanche.fell.connect(func(_to: Vector2) -> void: fell[0] += 1)
	var tries: int = 0
	for index in 3:
		for wait in TRY_FRAMES:
			for sister in pilot.party.members:
				sister.get_health().restore()
			await _place(pilot, index, hole[1] - side * 2.0, hole[3])
			var sister: Sister = pilot.who()
			ctx.press_key(key)
			while (sister.global_position.x - AvalanchePilot.column(hole[1])) * side < 0.0:
				await ctx.physics_frames(1)
			ctx.press_key(KEY_SPACE)
			await ctx.physics_frames(wait)
			if index == 2:
				ctx.release_key(KEY_SPACE)
				await ctx.physics_frames(1)
				ctx.press_key(KEY_SPACE)
			else:
				await ctx.tap_key(KEY_L)
			tries += 1
			for i in 100:
				await ctx.physics_frames(1)
				if fell[0] >= tries:
					break
			await ctx.physics_frames(6)
			ctx.release_key(KEY_SPACE)
			ctx.release_key(key)
			ctx.check(fell[0] == tries, "%s should fall short at %s (at %s, move at frame %d)" % [sister.name, hole[0], sister.global_position, wait])
			tries = fell[0]


func test_only_the_rope_crosses_the_first_cave_in(ctx: TestContext) -> void:
	await _check_hole_needs_the_rope(ctx, HOLES[0])


func test_only_the_rope_crosses_the_second_cave_in(ctx: TestContext) -> void:
	await _check_hole_needs_the_rope(ctx, HOLES[1])


func test_only_the_rope_crosses_the_third_cave_in(ctx: TestContext) -> void:
	await _check_hole_needs_the_rope(ctx, HOLES[2])


## Gigi's walls and Evie's slabs: everything the other two can do on the way
## leaves them on this side, and hers gets her through.
func _check_only_one_gets_past(ctx: TestContext, prop_name: String, owner: int, side: int, col: float, row: float) -> void:
	var pilot: AvalanchePilot = await _start(ctx)
	for boulder in pilot.avalanche.get_props().get_children():
		if boulder is FallingBoulder or boulder is Rubble:
			boulder.free()
	var block: Node2D = pilot.prop(prop_name)
	var key: Key = KEY_D if side == 1 else KEY_A
	var passed := func() -> bool: return (pilot.who().global_position.x - block.global_position.x) * side > 0.0
	for index in 3:
		if index == owner:
			continue
		for button: Key in [KEY_L, KEY_J, KEY_SPACE]:
			await _place(pilot, index, col, row)
			ctx.press_key(key)
			for i in 5:
				await ctx.tap_key(button, 4)
				await ctx.physics_frames(8)
			ctx.release_key(key)
			ctx.check(not passed.call(), "%s should not get past %s" % [pilot.who().name, prop_name])
	await _place(pilot, owner, col, row)
	ctx.press_key(key)
	await ctx.tap_key(KEY_L)
	for i in 60:
		if passed.call():
			break
		await ctx.physics_frames(1)
	ctx.release_key(key)
	ctx.check(passed.call(), "%s should get past %s (at %s)" % [pilot.who().name, prop_name, pilot.who().global_position])


func test_only_evie_gets_under_the_first_slab(ctx: TestContext) -> void:
	await _check_only_one_gets_past(ctx, "DuctHigh", AvalanchePilot.EVIE, -1, 9.0, 27.0)


func test_only_gigi_gets_through_the_first_wall(ctx: TestContext) -> void:
	await _check_only_one_gets_past(ctx, "WallHigh", AvalanchePilot.GIGI, 1, 20.0, 36.0)


func test_only_gigi_gets_through_the_second_wall(ctx: TestContext) -> void:
	await _check_only_one_gets_past(ctx, "WallLow", AvalanchePilot.GIGI, -1, 22.0, 83.0)


func test_only_evie_gets_under_the_second_slab(ctx: TestContext) -> void:
	await _check_only_one_gets_past(ctx, "DuctLow", AvalanchePilot.EVIE, -1, 14.0, 89.0)


## The two longer holes take one swing after another: a single one falls short
## however late she lets go.
func test_the_long_cave_ins_need_more_than_one_swing(ctx: TestContext) -> void:
	for hole: Array in [HOLES[1] + ["PointTwo"], HOLES[2] + ["PointFour"]]:
		var pilot: AvalanchePilot = await _start(ctx)
		(pilot.prop((hole[0] as String).replace("CaveIn", "Floor")) as CrumblingFloor).crumble(0.0)
		var fell: Array[int] = [0]
		pilot.avalanche.fell.connect(func(_to: Vector2) -> void: fell[0] += 1)
		for let_go: float in [20.0, 45.0, 70.0]:
			for sister in pilot.party.members:
				sister.get_health().restore()
			var before: int = fell[0]
			await _place(pilot, AvalanchePilot.LUCY, hole[1] - hole[2] * 2.0, hole[3])
			await pilot.swing(hole[1], hole[2], [hole[5]], 14, let_go)
			await ctx.physics_frames(10)
			ctx.check(pilot.swings > 0, "Setup: she should have caught the rope")
			ctx.check(fell[0] == before + 1, "One swing at %s should fall short, letting go %d px past the point (at %s)" % [hole[0], let_go, pilot.who().global_position])
		await ctx.reset()


func test_a_fall_costs_a_health_and_puts_her_back_on_the_ledge(ctx: TestContext) -> void:
	var pilot: AvalanchePilot = await _start(ctx)
	var hole: CaveIn = pilot.prop("CaveInTwo")
	await _place(pilot, 0, 23.0, 49.0)
	pilot.avalanche.longest_lead = 60.0
	await ctx.physics_frames(3)
	pilot.avalanche.longest_lead = 5000.0
	(pilot.prop("FloorTwo") as CrumblingFloor).crumble(0.0)
	await pilot.run(10.0, 52.0)
	await ctx.physics_frames(60)
	var gigi: Sister = pilot.who()
	ctx.check(gigi.get_health().health == gigi.get_health().max_health - 1, "It should cost 1 health")
	ctx.check(gigi.global_position.distance_to(hole.back_to) < 6.0 and gigi.is_on_floor(), "and she should stand on the ledge she fell from (at %s)" % gigi.global_position)
	ctx.check(gigi.global_position.y - pilot.avalanche.get_rock_y() >= pilot.avalanche.fall_lead - 4.0, "with some room to the rock again")
	ctx.check(pilot.avalanche.is_running() and gigi.global_position.y > pilot.avalanche.room.camera_top + 40.0, "and be on screen")


## Any of them may be knocked out on the way. The post in front of the shaft
## brings her back, so nobody is ever stuck without her ability.
func test_the_post_brings_everyone_back(ctx: TestContext) -> void:
	for index in 3:
		var pilot: AvalanchePilot = await _start(ctx)
		var sister: Sister = pilot.party.members[index]
		sister.get_health().take_damage(99)
		await ctx.physics_frames(60)
		ctx.check(pilot.party.is_down(sister), "Setup: %s should be down" % sister.name)
		pilot.party.fall_into_pit()
		await ctx.physics_frames(20)
		ctx.check(not pilot.party.is_down(sister) and sister.get_health().health == sister.get_health().max_health, "Being caught should bring %s back at the post" % sister.name)
		await ctx.reset()


func test_every_sister_clears_the_rubble(ctx: TestContext) -> void:
	for index in 3:
		var pilot: AvalanchePilot = await _start(ctx)
		var rubble: Rubble = pilot.prop("Rubble")
		await _place(pilot, index, 15.0, 27.0)
		await ctx.tap_key(KEY_A, 60)
		ctx.check(rubble.is_solid() and pilot.who().global_position.x > rubble.global_position.x, "Walking should not clear it")
		await _place(pilot, index, 14.0, 27.0)
		ctx.press_key(KEY_A)
		await ctx.physics_frames(2)
		await ctx.tap_key(KEY_L if index == 0 else KEY_J)
		var stopped: int = 0
		for i in 40:
			var x: float = pilot.who().global_position.x
			await ctx.physics_frames(1)
			if index == 0 and is_equal_approx(x, pilot.who().global_position.x) and pilot.who().global_position.x > rubble.global_position.x - 20.0:
				stopped += 1
		ctx.release_key(KEY_A)
		ctx.check(not rubble.is_solid(), "%s should clear it with one hit" % pilot.who().name)
		# The hit-stop freezes everything for a moment, her too.
		ctx.check(stopped <= 6, "A dash should not be held up (%d frames)" % stopped)
		await ctx.reset()


func test_cracked_floor_gives_way_and_the_smash_is_quicker(ctx: TestContext) -> void:
	for smash: bool in [false, true]:
		var pilot: AvalanchePilot = await _start(ctx)
		var cracked: CrumblingFloor = pilot.prop("CrackedHigh")
		await ctx.physics_frames(30)
		ctx.check(not cracked.is_broken(), "It should hold while no one stands on it")
		(pilot.prop("BoulderDrop") as Node).free()
		(pilot.prop("BoulderLane") as Node).free()
		await _place(pilot, AvalanchePilot.LUCY if smash else 0, 10.8 if smash else 14.0, 83.0)
		if smash:
			# From solid ground: up twice, over the cracks, and down.
			ctx.press_key(KEY_D)
			await ctx.tap_key(KEY_SPACE, 6)
			await ctx.physics_frames(2)
			await ctx.tap_key(KEY_SPACE, 3)
			ctx.release_key(KEY_D)
			ctx.check(not cracked.is_shaking(), "Setup: she should come from solid ground")
			var plunges: Array[int] = [0]
			(pilot.who().get_node("DoubleJump") as DoubleJumpAbility).plunged.connect(func() -> void: plunges[0] += 1)
			await ctx.tap_key(KEY_J)
			ctx.check(plunges[0] == 1, "Setup: she should start a smash")
		var stood: int = 0
		for i in 90:
			if cracked.is_broken():
				break
			await ctx.physics_frames(1)
			stood += 1 if pilot.who().is_on_floor() else 0
		ctx.check(cracked.is_broken(), "It should give way")
		if smash:
			ctx.check(stood <= 6, "Her smash should break it at once (%d frames)" % stood)
		else:
			ctx.check(stood >= 10, "It should shake first (%d frames)" % stood)
		await ctx.physics_frames(50)
		ctx.check(pilot.who().global_position.y > 84.0 * 16.0, "and drop her to the next floor (at %s)" % pilot.who().global_position)
		await ctx.reset()


func test_boulders_warn_first_and_hurt_who_stays(ctx: TestContext) -> void:
	var pilot: AvalanchePilot = await _start(ctx)
	var boulder: FallingBoulder = pilot.prop("BoulderFirst")
	var warned: Array[int] = [0]
	boulder.warned.connect(func() -> void: warned[0] += 1)
	await _place(pilot, 0, 14.0, 27.0)
	var gigi: Sister = pilot.who()
	gigi.get_health().restore()
	for i in 200:
		if not boulder.is_dangerous():
			break
		await ctx.physics_frames(1)
	var full: int = gigi.get_health().health
	await _place(pilot, 0, 14.0, 27.0)
	var before: int = warned[0]
	var warning: int = 0
	for i in 240:
		await ctx.physics_frames(1)
		if warned[0] > before:
			warning += 1
		if gigi.get_health().health < full:
			break
	ctx.check(gigi.get_health().health == full - 1, "Staying under it should cost 1 health")
	ctx.check(warning >= 40, "after a fair warning (%d frames)" % warning)


func test_evie_slides_under_the_shelf(ctx: TestContext) -> void:
	var times: Array[int] = [0, 0]
	for index in 2:
		var pilot: AvalanchePilot = await _start(ctx)
		await _place(pilot, index, 13.0, 97.0)
		ctx.press_key(KEY_D)
		for i in 240:
			await ctx.physics_frames(1)
			times[index] += 1
			var sister: Sister = pilot.who()
			if index == 1 and sister.global_position.x > AvalanchePilot.column(15.8):
				ctx.press_key(KEY_L)
			elif index == 0 and sister.is_on_wall() and sister.is_on_floor():
				ctx.press_key(KEY_SPACE)
			if sister.global_position.x > AvalanchePilot.column(20.5):
				break
		for key: Key in [KEY_D, KEY_L, KEY_SPACE]:
			ctx.release_key(key)
		ctx.check(pilot.who().global_position.x > AvalanchePilot.column(20.5), "%s should get past the shelf (at %s)" % [pilot.who().name, pilot.who().global_position])
		await ctx.reset()
	ctx.check(times[1] < times[0], "Evie's slide should be quicker than going over it (%d and %d frames)" % [times[1], times[0]])


## Whoever jumps over the cracked floor finds no other way down on the left:
## only the cracks lead on, to Evie's slab.
func test_nobody_drops_past_the_second_slab(ctx: TestContext) -> void:
	var pilot: AvalanchePilot = await _start(ctx)
	for index in 3:
		await _place(pilot, index, 9.0, 83.0)
		ctx.press_key(KEY_A)
		await ctx.physics_frames(120)
		ctx.release_key(KEY_A)
		ctx.check(pilot.who().global_position.y < 83.0 * 16.0, "%s should find no way down there (at %s)" % [pilot.who().name, pilot.who().global_position])
