extends RefCounted
## The avalanche in the Magic Cliffs cave: a timed race down a shaft, played
## with real button presses.

const LEVEL: String = "res://scenes/levels/magic_cliffs.tscn"
## In front of the shaft, next to its checkpoint.
const START: Vector2 = Vector2(2264, 124)
const BOTTOM_Y: float = 1200.0


## The sister in place `index`, about to walk into the shaft.
func _enter(ctx: TestContext, index: int) -> Array:
	var level: Node2D = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	for i in index:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(16)  # past the swap cooldown
	var party: Party = level.get_node("Party")
	party.get_active().global_position = START
	await ctx.physics_frames(20)
	return [level, party, level.get_node("Avalanche") as Avalanche]


func _walk_in(ctx: TestContext, avalanche: Avalanche) -> void:
	ctx.press_key(KEY_D)
	for i in 200:
		await ctx.physics_frames(1)
		if avalanche.is_running():
			break
	ctx.release_key(KEY_D)


## All the way down with real buttons. Whoever starts, Lucy takes the rope.
func _check_descent(ctx: TestContext, index: int) -> void:
	var setup: Array = await _enter(ctx, index)
	var party: Party = setup[1]
	var avalanche: Avalanche = setup[2]
	ctx.check((setup[0].get_node("CheckpointShaft") as Checkpoint).is_lit(), "There should be a checkpoint in front of the shaft")
	ctx.check(not avalanche.is_running(), "Nothing should start before she walks in")
	var pilot := AvalanchePilot.new(ctx, setup[0])
	await pilot.walk_in()
	ctx.check(avalanche.is_running() and avalanche.entry_door.is_closed(), "Walking in should start it and shut the way back")
	var done: bool = await pilot.go_down()
	print("From %s: %.1f s, the rock %s px behind, %.0f at the nearest" % [party.members[index].name, avalanche.get_elapsed() - avalanche.warning_time, pilot.leads.map(roundi), pilot.nearest])
	ctx.check(done, "She should get out (at %s)" % pilot.who().global_position)
	for sister in party.members:
		ctx.check(sister.get_health().health == sister.get_health().max_health, "%s should not be hurt" % sister.name)
	for lead in pilot.leads:
		ctx.check(lead > 60.0 and lead <= avalanche.longest_lead + 8.0, "Every part should leave her some room (%.0f px)" % lead)
	ctx.check(pilot.swings >= 5, "It should take one swing, then two, then two or three (%d)" % pilot.swings)
	ctx.check(avalanche.exit_door.is_closed(), "The rock should shut the shaft behind her")
	await ctx.physics_frames(30)
	ctx.check((setup[0].get_node("RoomCamera") as RoomCamera).current_room.name == &"CaveExit", "She should be in the way out")
	ctx.press_key(KEY_A)
	await ctx.physics_frames(60)
	ctx.release_key(KEY_A)
	ctx.check(avalanche.has_escaped() and pilot.who().global_position.x > 2832.0, "There should be no way back in")


func test_the_way_down_starting_as_gigi(ctx: TestContext) -> void:
	await _check_descent(ctx, 0)


func test_the_way_down_starting_as_evie(ctx: TestContext) -> void:
	await _check_descent(ctx, 1)


func test_the_way_down_starting_as_lucy(ctx: TestContext) -> void:
	await _check_descent(ctx, 2)


func test_standing_still_gets_her_caught_and_starts_it_over(ctx: TestContext) -> void:
	var setup: Array = await _enter(ctx, 0)
	var party: Party = setup[1]
	var avalanche: Avalanche = setup[2]
	var gigi: Sister = party.get_active()
	await _walk_in(ctx, avalanche)
	var hits: Array[int] = [0]
	gigi.get_health().damaged.connect(func(_a: Variant, _b: Variant) -> void: hits[0] += 1)
	for i in 1200:
		await ctx.physics_frames(1)
		if gigi.global_position.distance_to(START) < 30.0:
			break
	ctx.check(hits[0] == 1, "Being caught should hurt once (%d hits)" % hits[0])
	ctx.check(gigi.global_position.distance_to(START) < 30.0, "She should be back in front of the shaft (at %s)" % gigi.global_position)
	await ctx.physics_frames(10)
	ctx.check(gigi.get_health().health == gigi.get_health().max_health, "and the repair post should mend her")
	ctx.check(not avalanche.is_running() and not avalanche.floor_piece.is_broken() and not avalanche.entry_door.is_closed(), "Everything should be back in place")
	ctx.check(avalanche.room.camera_top == -30 and not avalanche.run_sign.visible, "with the screen back at the top")
	await _walk_in(ctx, avalanche)
	await ctx.physics_frames(100)
	ctx.check(avalanche.is_running() and avalanche.floor_piece.is_broken(), "and it should start the same way again")


func test_a_lost_team_starts_in_front_of_the_shaft(ctx: TestContext) -> void:
	var setup: Array = await _enter(ctx, 0)
	var party: Party = setup[1]
	var avalanche: Avalanche = setup[2]
	await _walk_in(ctx, avalanche)
	await ctx.physics_frames(150)
	for sister in party.members:
		sister.get_health().take_damage(99)
	await ctx.physics_frames(60)
	var active: Sister = party.get_active()
	ctx.check(active.global_position.distance_to(START) < 30.0 and active.get_health().health == active.get_health().max_health, "The team should come back whole (at %s)" % active.global_position)
	ctx.check(not avalanche.is_running() and not avalanche.floor_piece.is_broken(), "and the shaft should be ready again")


func test_the_rock_waits_while_paused(ctx: TestContext) -> void:
	var setup: Array = await _enter(ctx, 0)
	var avalanche: Avalanche = setup[2]
	await _walk_in(ctx, avalanche)
	await ctx.physics_frames(150)
	ctx.tree.paused = true
	var rock_y: float = avalanche.get_rock_y()
	await ctx.physics_frames(30)
	ctx.check(avalanche.get_rock_y() == rock_y, "The rock should wait while the game is paused")
	ctx.tree.paused = false
