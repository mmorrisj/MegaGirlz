extends RefCounted
## The Old Works' second three rooms: Hush stops something, and the right
## sister finishes it, with real buttons and time in hand. Nobody does it
## without both of them.

const LEVEL: String = "res://scenes/levels/old_works.tscn"
const GIGI: int = 0
const EVIE: int = 1
const LUCY: int = 2
const HUSH: int = 3
const FLOOR: float = 208.0
const PLATFORM: float = 144.0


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


## Runs right until she is at `x`, for at most `frames`.
func _run_to(ctx: TestContext, level: Node, x: float, frames: int = 200) -> void:
	ctx.press_key(KEY_D)
	for i in frames:
		if _who(level).global_position.x >= x:
			return
		await ctx.physics_frames(1)


func _let_go(ctx: TestContext) -> void:
	for key: Key in [KEY_A, KEY_D, KEY_SPACE, KEY_L, KEY_J, KEY_S, KEY_W]:
		ctx.release_key(key)


## Hush calls, then `key` `times` times to the sister who finishes it.
func _stop_and_swap(ctx: TestContext, key: Key, times: int, dawdle: int) -> void:
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(12 + dawdle)
	for i in times:
		if i > 0:
			await ctx.physics_frames(13)
		await ctx.tap_key(key)


func test_evie_throws_between_the_still_blades(ctx: TestContext) -> void:
	for x: float in [2550.0, 2562.0, 2574.0]:
		for dawdle: int in [0, 20]:
			var level: Node = await _enter(ctx, HUSH, Vector2(x, PLATFORM))
			var gate: ArenaGate = level.get_node("FanGate")
			ctx.check(gate.is_closed(), "The gate should start shut")
			await ctx.tap_key(KEY_D)
			await _stop_and_swap(ctx, KEY_Q, 2, dawdle)
			ctx.check(_who(level).name == &"Evie", "Two presses should bring Evie (%s)" % _who(level).name)
			await ctx.tap_key(KEY_J)
			for i in 60:
				if not gate.is_closed():
					break
				await ctx.physics_frames(1)
			var left: float = _stoppable(level, "Fan")._time_left
			ctx.check(not gate.is_closed(), "Her star should open the gate (from %.0f)" % x)
			ctx.check(left >= 0.5, "with time in hand (%.2f s)" % left)


func test_the_turning_fan_stops_every_star(ctx: TestContext) -> void:
	var level: Node = await _enter(ctx, EVIE, Vector2(2568, PLATFORM))
	await ctx.tap_key(KEY_D)
	for i in 12:
		await ctx.tap_key(KEY_J)
		await ctx.physics_frames(25 + i)
	ctx.check((level.get_node("FanGate") as ArenaGate).is_closed(), "No star should get past it")


func test_nobody_fits_through_the_fan(ctx: TestContext) -> void:
	for index: int in [GIGI, EVIE, LUCY]:
		var level: Node = await _enter(ctx, HUSH, Vector2(2568, PLATFORM))
		await ctx.tap_key(KEY_L)
		await ctx.physics_frames(12)
		await _place(ctx, level, index, Vector2(2550, PLATFORM))
		(level.get_node("Fan/Stoppable") as Stoppable).stop(3.0)
		ctx.press_key(KEY_D)
		await ctx.physics_frames(8)
		ctx.press_key(KEY_SPACE)
		await ctx.physics_frames(10)
		await ctx.tap_key(KEY_L)
		await ctx.physics_frames(60)
		_let_go(ctx)
		ctx.check(_who(level).global_position.x < 2620.0 or _who(level).global_position.y > 160.0, "%s should not be in there (at %s)" % [_who(level).name, _who(level).global_position])


func test_lucy_swings_while_the_hook_hangs_still(ctx: TestContext) -> void:
	for dawdle: int in [0, 20]:
		# From a little before the edge and from the edge, catching early or late.
		for edge: float in [2992.0, 3008.0]:
			for wait: int in [14, 20, 26]:
				var level: Node = await _enter(ctx, HUSH, Vector2(2970, FLOOR))
				await _stop_and_swap(ctx, KEY_Q, 1, dawdle)
				await _run_to(ctx, level, edge)
				ctx.press_key(KEY_SPACE)
				await ctx.physics_frames(wait)
				ctx.press_key(KEY_L)
				await ctx.physics_frames(2)
				var rope: GrappleAbility = _who(level).get_node("Grapple")
				var what: String = "(edge %.0f, catch %d, late %d)" % [edge, wait, dawdle]
				ctx.check(rope.is_attached(), "The rope should catch the still hook " + what)
				var left: float = _stoppable(level, "Crane")._time_left
				ctx.check(left >= 0.5, "with time in hand (%.2f s) %s" % [left, what])
				for i in 150:
					await ctx.physics_frames(1)
					var at: Vector2 = _who(level).global_position
					if at.x > 3210.0 and _who(level).velocity.y < 0.0:
						break
				ctx.check(rope.is_attached(), "Her weight should keep it still " + what)
				ctx.release_key(KEY_L)
				ctx.release_key(KEY_SPACE)
				if wait < 20:
					# Caught early she hangs low: her air jump makes up for it.
					await ctx.physics_frames(8)
					ctx.press_key(KEY_SPACE)
				await ctx.physics_frames(60)
				_let_go(ctx)
				ctx.check(_who(level).global_position.x > 3290.0 and _who(level).global_position.y < 190.0, "She should be across (at %s) %s" % [_who(level).global_position, what])


func test_the_whipping_hook_cannot_be_caught(ctx: TestContext) -> void:
	var level: Node = await _enter(ctx, LUCY, Vector2(2950, FLOOR))
	for wait in range(4, 40, 4):
		await _place(ctx, level, LUCY, Vector2(2950, FLOOR))
		await _run_to(ctx, level, 3008.0)
		ctx.press_key(KEY_SPACE)
		await ctx.physics_frames(wait)
		ctx.press_key(KEY_L)
		await ctx.physics_frames(3)
		ctx.check(not (_who(level).get_node("Grapple") as GrappleAbility).is_attached(), "Too fast to catch (%d)" % wait)
		_let_go(ctx)
		await ctx.physics_frames(70)


## Each sister's farthest jump falls short, and so does a relay in the air.
func test_nobody_jumps_the_pit(ctx: TestContext) -> void:
	for index: int in [GIGI, EVIE, LUCY, HUSH]:
		var level: Node = await _enter(ctx, index, Vector2(2940, FLOOR))
		for wait: int in [10, 20, 28, 36]:
			await _place(ctx, level, index, Vector2(2940, FLOOR))
			await _run_to(ctx, level, 3010.0)
			ctx.press_key(KEY_SPACE)
			await ctx.physics_frames(wait)
			if index == LUCY:
				ctx.release_key(KEY_SPACE)
				await ctx.physics_frames(1)
				ctx.press_key(KEY_SPACE)
				# And on with Gigi's dash.
				for i in 2:
					await ctx.physics_frames(12)
					await ctx.tap_key(KEY_Q)
				await ctx.physics_frames(2)
			await ctx.tap_key(KEY_L)
			await ctx.physics_frames(80)
			_let_go(ctx)
			ctx.check(_who(level).global_position.x < 3282.0, "No jump should cross it (%d, at %s)" % [wait, _who(level).global_position])


func test_a_fall_leads_back_to_the_post(ctx: TestContext) -> void:
	var level: Node = await _enter(ctx, LUCY, Vector2(2928, FLOOR))
	await ctx.physics_frames(10)
	var lucy: Sister = _who(level)
	lucy.arrive_at(Vector2(3100, 180), 0.0)
	await ctx.physics_frames(90)
	ctx.check(absf(lucy.global_position.x - 2928.0) < 20.0, "She should stand at the room's post (at %s)" % lucy.global_position)


func test_gigi_dashes_through_where_it_stopped(ctx: TestContext) -> void:
	for dawdle: int in [0, 20]:
		for moment in range(0, 114, 19):
			var level: Node = await _enter(ctx, HUSH, Vector2(3502, FLOOR))
			var gate: SlidingGate = level.get_node("SlidingGate")
			# She waits until it comes her way, at any moment of its slide.
			await ctx.physics_frames(moment)
			for i in 120:
				if gate.global_position.x < 3556.0:
					break
				await ctx.physics_frames(1)
			await _stop_and_swap(ctx, KEY_E, 1, dawdle)
			ctx.check((gate.get_node("Stoppable") as Stoppable).is_stopped(), "She should reach it (%d)" % moment)
			ctx.check(gate.global_position.x < 3610.0, "It should have stopped over the floor (at %.0f)" % gate.global_position.x)
			var left: float = 0.0
			ctx.press_key(KEY_D)
			for i in 90:
				if not is_instance_valid(gate):
					break
				left = (gate.get_node("Stoppable") as Stoppable)._time_left
				if gate.global_position.x - _who(level).global_position.x < 40.0:
					await ctx.tap_key(KEY_L)
				await ctx.physics_frames(1)
			ctx.release_key(KEY_D)
			ctx.check(not is_instance_valid(gate), "Her dash should break it (%d)" % moment)
			ctx.check(left >= 0.5, "with time in hand (%.2f s)" % left)
			ctx.check(_who(level).get_health().health == _who(level).get_health().max_health, "and unhurt")
			await ctx.physics_frames(30)
			_let_go(ctx)


func test_the_gate_burns_whoever_runs_into_it(ctx: TestContext) -> void:
	for index: int in [GIGI, EVIE, LUCY, HUSH]:
		var level: Node = await _enter(ctx, index, Vector2(3490, FLOOR))
		for late in range(0, 114, 19):
			await _place(ctx, level, index, Vector2(3490, FLOOR))
			await ctx.physics_frames(late)
			var burns: Array[int] = [0]
			var gate: SlidingGate = level.get_node("SlidingGate")
			var count: Callable = func() -> void: burns[0] += 1
			gate.caught.connect(count)
			ctx.press_key(KEY_D)
			await ctx.physics_frames(4)
			if index != HUSH:
				ctx.press_key(KEY_L)
			for i in 130:
				# Everything they have: jumps too.
				if i % 40 == 0:
					ctx.press_key(KEY_SPACE)
				elif i % 40 == 30:
					ctx.release_key(KEY_SPACE)
				await ctx.physics_frames(1)
				if burns[0] > 0 or _who(level).global_position.x > 3710.0:
					break
			_let_go(ctx)
			gate.caught.disconnect(count)
			ctx.check(burns[0] > 0, "%s should be burned, %d frames in (at %s)" % [_who(level).name, late, _who(level).global_position])


## Once the light is gone, everyone gets over the gap it slid across.
func test_everyone_jumps_the_gap_behind_the_light(ctx: TestContext) -> void:
	for index: int in [GIGI, EVIE, LUCY, HUSH]:
		var level: Node = await _enter(ctx, index, Vector2(3490, FLOOR))
		level.get_node("SlidingGate").free()
		await _run_to(ctx, level, 3606.0)
		ctx.press_key(KEY_SPACE)
		await ctx.physics_frames(60)
		_let_go(ctx)
		ctx.check(_who(level).global_position.x > 3674.0 and _who(level).global_position.y < 190.0, "She should be over it (at %s)" % _who(level).global_position)
