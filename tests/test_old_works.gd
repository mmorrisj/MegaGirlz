extends RefCounted
## The Old Works' first three rooms: Hush gets through each one with real
## buttons, and none of her sisters does.

const LEVEL: String = "res://scenes/levels/old_works.tscn"
const GIGI: int = 0
const EVIE: int = 1
const LUCY: int = 2
const HUSH: int = 3
const FLOOR: float = 208.0


func _enter(ctx: TestContext, index: int, feet: Vector2) -> Node:
	ctx.tree.paused = false  # An earlier test may have ended mid-scroll.
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(10)
	for node in level.get_children():
		if node is PatrolBot or node is TurretBot or node is SwoopBot:
			node.queue_free()
	await _place(ctx, level, index, feet)
	return level


func _place(ctx: TestContext, level: Node, index: int, feet: Vector2) -> void:
	var party: Party = level.get_node("Party")
	for sister in party.members:
		sister.get_health().restore()
	while party.members[index] != party.get_active():
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(20)
	party.get_active().arrive_at(feet - Vector2(0, 21), 0.0)
	await ctx.physics_frames(15)


func _who(level: Node) -> Sister:
	return (level.get_node("Party") as Party).get_active()


func _stoppable(level: Node, machine: String) -> Stoppable:
	return level.get_node(machine + "/Stoppable")


## The time in hand is measured as she leaves the machine: she needs it no more.
## Runs right until she is at `x`, for at most `frames`.
func _run_to(ctx: TestContext, level: Node, x: float, frames: int = 200) -> void:
	ctx.press_key(KEY_D)
	for i in frames:
		if _who(level).global_position.x >= x:
			return
		await ctx.physics_frames(1)


func _land(ctx: TestContext, level: Node) -> void:
	await ctx.physics_frames(3)
	for i in 120:
		if _who(level).is_on_floor():
			return
		await ctx.physics_frames(1)


func _let_go(ctx: TestContext) -> void:
	for key: Key in [KEY_A, KEY_D, KEY_SPACE, KEY_L, KEY_J, KEY_S, KEY_W]:
		ctx.release_key(key)


## A running jump from `edge`, with her own move `wait` frames into it: the
## farthest and highest a sister gets.
func _leap(ctx: TestContext, level: Node, edge: float, wait: int, key: Key) -> void:
	await _run_to(ctx, level, edge)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(wait)
	if key == KEY_SPACE:
		ctx.release_key(KEY_SPACE)
		await ctx.physics_frames(1)
		ctx.press_key(KEY_SPACE)
	else:
		await ctx.tap_key(key)
	await ctx.physics_frames(70)
	_let_go(ctx)


func test_hush_leads_a_team_of_four(ctx: TestContext) -> void:
	var level: Node = await ctx.load_room(LEVEL)
	await ctx.physics_frames(10)
	var party: Party = level.get_node("Party")
	ctx.check(party.members.size() == 4 and party.get_active() == party.members[HUSH], "She should go first")
	await ctx.tap_key(KEY_E)
	ctx.check(party.get_active() == party.members[GIGI], "After her comes Gigi")
	await ctx.physics_frames(16)
	await ctx.tap_key(KEY_Q)
	ctx.check(party.get_active() == party.members[HUSH], "and Q leads back to her")


## Nobody is hurt at the start for taking her time.
func test_it_is_safe_to_stand_at_the_start(ctx: TestContext) -> void:
	ctx.tree.paused = false
	var level: Node = await ctx.load_room(LEVEL)
	var hush: Sister = _who(level)
	await ctx.physics_frames(60 * 40)
	ctx.check(hush.get_health().health == hush.get_health().max_health, "40 seconds should cost her nothing (%d left)" % hush.get_health().health)
	ctx.check(_who(level) == hush, "and she should still be on stage")


## Stopped low, the lift carries her up when it wakes.
func test_hush_rides_the_lift(ctx: TestContext) -> void:
	var rides: int = 0
	for height: float in [196.0, 170.0, 145.0]:
		for falling: bool in [true, false]:
			var level: Node = await _enter(ctx, HUSH, Vector2(1190, FLOOR))
			var lift: MadLift = level.get_node("Lift")
			ctx.check(not lift.holds(), "Nobody can stand on it while it is mad")
			var before: float = lift.global_position.y
			for i in 200:
				await ctx.physics_frames(1)
				var at: float = lift.global_position.y
				if absf(at - height) < 14.0 and (at > before) == falling:
					break
				before = at
			await ctx.tap_key(KEY_L)
			await ctx.physics_frames(24)
			if not lift.holds() or lift.global_position.y < 144.0:
				continue  # Too high to jump to: she waits and tries again.
			rides += 1
			await _run_to(ctx, level, 1194.0)
			ctx.press_key(KEY_SPACE)
			await _run_to(ctx, level, 1232.0)
			ctx.release_key(KEY_D)
			ctx.release_key(KEY_SPACE)
			await _land(ctx, level)
			ctx.check(_stoppable(level, "Lift")._time_left >= 0.5, "She should be on it with time in hand (%.2f s)" % _stoppable(level, "Lift")._time_left)
			await ctx.physics_frames(190)
			ctx.check(_who(level).global_position.y < 64.0, "It should have carried her up and waited (at %s)" % _who(level).global_position)
			await _run_to(ctx, level, 1290.0, 60)
			_let_go(ctx)
			ctx.check(_who(level).global_position.x > 1285.0 and _who(level).is_on_floor(), "She should walk off onto the ledge (at %s)" % _who(level).global_position)
			await ctx.physics_frames(45)
			ctx.check(lift.state == MadLift.State.MAD and not lift.holds(), "and it should go mad again")
	ctx.check(rides >= 4, "Most moments should do (%d of 6)" % rides)


func _check_nobody_else_rides(ctx: TestContext, index: int, key: Key) -> void:
	var level: Node = await _enter(ctx, index, Vector2(1100, FLOOR))
	for edge: float in [1150.0, 1236.0]:
		for wait: int in [8, 16, 19, 22, 25, 30, 38]:
			await _place(ctx, level, index, Vector2(1100, FLOOR))
			await _leap(ctx, level, edge, wait, key)
			ctx.check(_who(level).global_position.y > 64.0, "%s should not get up there (move at frame %d, at %s)" % [_who(level).name, wait, _who(level).global_position])


func test_gigi_cannot_take_the_lift(ctx: TestContext) -> void:
	await _check_nobody_else_rides(ctx, GIGI, KEY_L)


func test_evie_cannot_take_the_lift(ctx: TestContext) -> void:
	await _check_nobody_else_rides(ctx, EVIE, KEY_L)


func test_lucy_cannot_take_the_lift(ctx: TestContext) -> void:
	await _check_nobody_else_rides(ctx, LUCY, KEY_SPACE)


func test_hush_walks_under_the_hammers(ctx: TestContext) -> void:
	# From different moments of their beat, and from near and far.
	for late: int in [0, 7, 13, 20, 26]:
		var level: Node = await _enter(ctx, HUSH, Vector2(1600, FLOOR))
		await ctx.physics_frames(late)
		await _run_to(ctx, level, 1642.0 + late)
		ctx.release_key(KEY_D)
		await ctx.tap_key(KEY_L)
		await ctx.physics_frames(24)
		await _run_to(ctx, level, 1750.0, 90)
		_let_go(ctx)
		var left: float = _stoppable(level, "HammerRight")._time_left
		ctx.check(_who(level).global_position.x > 1745.0, "She should be through (at %s)" % _who(level).global_position)
		ctx.check(left >= 0.5, "with time in hand (%.2f s)" % left)
		ctx.check(_who(level).get_health().health == _who(level).get_health().max_health, "and unhurt")


func _check_nobody_else_passes(ctx: TestContext, index: int) -> void:
	var level: Node = await _enter(ctx, index, Vector2(1600, FLOOR))
	var caught: Array[int] = [0]
	for hammer in ["HammerLeft", "HammerRight"]:
		(level.get_node(hammer) as Hammer).caught.connect(func() -> void: caught[0] += 1)
	# From many moments of their beat, running and with her own move.
	for late in range(0, 60, 5):
		await _place(ctx, level, index, Vector2(1620, FLOOR))
		await ctx.physics_frames(late)
		var before: int = caught[0]
		ctx.press_key(KEY_D)
		await ctx.physics_frames(8)
		ctx.press_key(KEY_L)
		for i in 70:
			await ctx.physics_frames(1)
			if caught[0] > before or _who(level).global_position.x > 1750.0:
				break
		_let_go(ctx)
		ctx.check(caught[0] == before + 1 and _who(level).global_position.x < 1700.0, "%s should be caught, %d frames in (at %s)" % [_who(level).name, late, _who(level).global_position])


func test_gigi_cannot_pass_the_hammers(ctx: TestContext) -> void:
	await _check_nobody_else_passes(ctx, GIGI)


func test_evie_cannot_pass_the_hammers(ctx: TestContext) -> void:
	await _check_nobody_else_passes(ctx, EVIE)


func test_lucy_cannot_pass_the_hammers(ctx: TestContext) -> void:
	await _check_nobody_else_passes(ctx, LUCY)


## The robot never dives; stopped, its head is a step to the ledge.
func test_hush_climbs_by_the_robot(ctx: TestContext) -> void:
	for spot: float in [2208.0, 2211.0, 2214.0]:
		# She needn't jump from the very edge.
		for off: float in [0.0, 8.0]:
			var level: Node = await _enter(ctx, HUSH, Vector2(2143, 192))
			await _wait_for_bot(ctx, level, spot)
			await _climb_by_the_robot(ctx, level, off)


func _wait_for_bot(ctx: TestContext, level: Node, spot: float) -> void:
	for i in 400:
		if level.get_node("Hatch").get_child_count() > 0 and absf(_bot(level).global_position.x - spot) < 1.5:
			return
		await ctx.physics_frames(1)


func _bot(level: Node) -> SwoopBot:
	return level.get_node("Hatch").get_child(0)


func _climb_by_the_robot(ctx: TestContext, level: Node, off: float) -> void:
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(24)
	ctx.check((_bot(level).get_node("Stoppable") as Stoppable).is_stopped(), "She should reach it from the step (at %s)" % _bot(level).global_position)
	await _run_to(ctx, level, 2144.0 - off)
	ctx.press_key(KEY_SPACE)
	await _run_to(ctx, level, _bot(level).global_position.x - 6.0)
	ctx.release_key(KEY_D)
	await _land(ctx, level)
	ctx.release_key(KEY_SPACE)
	ctx.check(_who(level).global_position.y < 120.0, "She should stand on its head (at %s)" % _who(level).global_position)
	await _run_to(ctx, level, _bot(level).global_position.x + 10.0 - off)
	ctx.press_key(KEY_SPACE)
	var left: float = (_bot(level).get_node("Stoppable") as Stoppable)._time_left
	await _land(ctx, level)
	_let_go(ctx)
	ctx.check(_who(level).global_position.y < 64.0 and _who(level).global_position.x > 2282.0, "She should be on the ledge (at %s)" % _who(level).global_position)
	ctx.check(left >= 0.5, "with time in hand (%.2f s)" % left)


## She needs the robot, so the hatch puts out another, and another.
func test_a_lost_robot_is_replaced(ctx: TestContext) -> void:
	var level: Node = await _enter(ctx, HUSH, Vector2(2143, 192))
	for i in 2:
		_bot(level).get_health().take_damage(99)
		await ctx.physics_frames(60)
		ctx.check(level.get_node("Hatch").get_child_count() == 0, "It should be gone")
		await ctx.physics_frames(90)
		ctx.check(level.get_node("Hatch").get_child_count() == 1 and _bot(level).guard_range == 0.0, "and another just like it should come")
	await _place(ctx, level, HUSH, Vector2(2143, 192))
	await _wait_for_bot(ctx, level, 2211.0)
	await _climb_by_the_robot(ctx, level, 0.0)


func _check_nobody_else_climbs(ctx: TestContext, index: int, key: Key) -> void:
	var level: Node = await _enter(ctx, index, Vector2(2070, 192))
	for from: Vector2 in [Vector2(2070, 192), Vector2(2180, FLOOR)]:
		for wait: int in [8, 16, 19, 22, 25, 30, 38]:
			await _place(ctx, level, index, from)
			await _leap(ctx, level, 2146.0 if from.y < FLOOR else 2246.0, wait, key)
			ctx.check(_who(level).global_position.y > 64.0, "%s should not get up there (from %s, move at frame %d, at %s)" % [_who(level).name, from, wait, _who(level).global_position])


func test_gigi_cannot_climb_to_the_ledge(ctx: TestContext) -> void:
	await _check_nobody_else_climbs(ctx, GIGI, KEY_L)


func test_evie_cannot_climb_to_the_ledge(ctx: TestContext) -> void:
	await _check_nobody_else_climbs(ctx, EVIE, KEY_L)


func test_lucy_cannot_climb_to_the_ledge(ctx: TestContext) -> void:
	await _check_nobody_else_climbs(ctx, LUCY, KEY_SPACE)


## One after another in the same jump: Lucy's air jump, then Gigi's dash, and
## the other way around, at a good player's pace. (Frame-perfect, the first does
## reach the robot's ledge: a trick for speedrunners, and it leads on.)
func _relay(ctx: TestContext, level: Node, edge: float, first: int, wait: int) -> void:
	await _run_to(ctx, level, edge)
	await _hold_jump(ctx, wait)
	if first == GIGI:
		await ctx.tap_key(KEY_L)
		await ctx.physics_frames(9)
	else:
		await _hold_jump(ctx, 12)
	for i in 2:
		await ctx.tap_key(KEY_E if first == GIGI else KEY_Q)
		await ctx.physics_frames(13)
	if first == GIGI:
		await _hold_jump(ctx, 20)
	else:
		await ctx.tap_key(KEY_L)
	await ctx.physics_frames(60)
	_let_go(ctx)


func _hold_jump(ctx: TestContext, frames: int) -> void:
	ctx.release_key(KEY_SPACE)
	await ctx.physics_frames(1)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(frames)


func test_no_relay_reaches_the_lifts_ledge(ctx: TestContext) -> void:
	for first: int in [GIGI, LUCY]:
		var level: Node = await _enter(ctx, first, Vector2(1100, FLOOR))
		for wait: int in [10, 16, 20, 24, 30, 40]:
			await _place(ctx, level, first, Vector2(1100, FLOOR))
			await _relay(ctx, level, 1168.0, first, wait)
			ctx.check(_who(level).global_position.y > 64.0, "A relay from %d should not get up there (%d frames, at %s)" % [first, wait, _who(level).global_position])


func test_no_relay_climbs_to_the_ledge(ctx: TestContext) -> void:
	for first: int in [GIGI, LUCY]:
		var level: Node = await _enter(ctx, first, Vector2(2070, 192))
		for wait: int in [10, 16, 20, 24, 30, 40]:
			await _place(ctx, level, first, Vector2(2070, 192))
			await _relay(ctx, level, 2146.0, first, wait)
			ctx.check(_who(level).global_position.y > 64.0, "A relay from %d should not get up there (%d frames, at %s)" % [first, wait, _who(level).global_position])


## Even Hush caught with her last health gets everyone back on their feet.
func test_a_lost_hush_comes_back(ctx: TestContext) -> void:
	var level: Node = await _enter(ctx, HUSH, Vector2(1520, FLOOR))
	var party: Party = level.get_node("Party")
	var hush: Sister = party.members[HUSH]
	hush.get_health().take_damage(hush.get_health().health - 1)
	hush.arrive_at(Vector2(1690, 187), 0.0)
	await ctx.physics_frames(150)
	ctx.check(party.get_active() != hush, "Setup: a sister should have taken over")
	ctx.check(absf(party.get_active().global_position.x - 1520.0) < 20.0, "She should stand at the room's post (at %s)" % party.get_active().global_position)
	ctx.check(not party.is_down(hush), "and it should have repaired Hush")


func test_the_link_leads_there_and_the_door_ends_it(ctx: TestContext) -> void:
	var main: Main = ctx.load_game()
	await ctx.physics_frames(3)
	ctx.check(main.start_practice("works"), "There should be a room called works")
	await ctx.physics_frames(10)
	var level: Node = main.current
	await _place(ctx, level, HUSH, Vector2(6194, FLOOR))
	ctx.press_key(KEY_D)
	await ctx.physics_frames(180)
	ctx.release_key(KEY_D)
	ctx.check(main.current is TitleScreen and main.cleared.is_empty(), "The door should lead to the title and save nothing")
