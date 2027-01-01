extends RefCounted
## The Old Works' searchlights: three yards crossed with real buttons, from any
## moment of the lamps' sweep, and what the lamps see and don't see.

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


func _yard(level: Node, n: int) -> SearchlightYard:
	return level.get_node("Yard%d" % n)


## Her body if she stood at `x` in the yard.
func _box(yard: SearchlightYard, x: float) -> Rect2:
	return Rect2(yard.global_position.x + x - 6.0, FLOOR - 41.0, 12, 40)


## Would a run from `from` to `to`, `later` seconds from now and after standing
## for `pause`, stay out of the sweeping lights?
func _is_clear(yard: SearchlightYard, from: float, to: float, later: float, pause: float) -> bool:
	var lit: float = 0.0
	var time: float = 0.0
	var x: float = from
	while x < to:
		time += 1.0 / 30.0
		if time > pause:
			x += 140.0 / 30.0
		var hidden: bool = yard.get_covers().any(func(cover: LiftingCover) -> bool: return cover.hides(yard.global_position + Vector2(x, -21)))
		var seen: bool = yard.get_lamps().any(func(lamp: Searchlight) -> bool: return lamp.aim != lamp.aim_end and lamp.sees(_box(yard, x), later + time))
		lit = lit + 1.0 / 30.0 if seen and not hidden else 0.0
		if lit > 0.1:
			return false
	return true


## She watches the lamps and goes once the way stays clear, now and a moment later.
func _wait_for_gap(ctx: TestContext, yard: SearchlightYard, from: float, to: float, pause: float = 0.0) -> bool:
	for i in 240:
		if _is_clear(yard, from, to, 0.0, pause) and _is_clear(yard, from, to, 0.13, pause):
			return true
		await ctx.physics_frames(1)
	return false


func _stop_at(ctx: TestContext, level: Node, x: float) -> void:
	await _run_to(ctx, level, x)
	ctx.release_key(KEY_D)


## Silence from behind a crate, then past the lamp to `to`. Returns what was
## left of the silence as she left the light.
func _slip_past(ctx: TestContext, level: Node, yard: SearchlightYard, lamp: String, from: float, dark: float, to: float) -> float:
	var ability: SilenceAbility = _who(level).get_node("Silence")
	while not ability.is_ready():
		await ctx.physics_frames(1)
	ctx.check(await _wait_for_gap(ctx, yard, from, to, 0.35), "There should be a gap")
	await ctx.tap_key(KEY_L)
	await _run_to(ctx, level, yard.global_position.x + dark)
	var left: float = (yard.get_node(lamp + "/Stoppable") as Stoppable)._time_left
	await _stop_at(ctx, level, yard.global_position.x + to)
	return left


func test_hush_crosses_the_first_yard(ctx: TestContext) -> void:
	for phase in range(0, 120, 24):
		var level: Node = await _enter(ctx, HUSH, Vector2(3880, FLOOR))
		var yard: SearchlightYard = _yard(level, 1)
		var seen: Array[int] = [0]
		yard.seen.connect(func() -> void: seen[0] += 1)
		await ctx.physics_frames(phase)
		ctx.check(await _wait_for_gap(ctx, yard, 40.0, 116.0), "There should be a gap to the crate")
		await _stop_at(ctx, level, 3976.0)
		var left: float = await _slip_past(ctx, level, yard, "LowLeft", 140.0, 258.0, 290.0)
		ctx.check(left >= 0.5, "with time in hand at the first lamp (%.2f s, %d)" % [left, phase])
		var cover: LiftingCover = yard.get_node("Cover2")
		ctx.check(cover.is_down(), "The second crate should be there")
		left = await _slip_past(ctx, level, yard, "LowRight", 300.0, 404.0, 424.0)
		ctx.check(left >= 0.5, "with time in hand at the second lamp (%.2f s, %d)" % [left, phase])
		ctx.check(seen[0] == 0, "Nobody should have seen her (%d)" % phase)
		_let_go(ctx)


func test_evie_and_gigi_cross_the_second_yard(ctx: TestContext) -> void:
	for phase in range(0, 120, 24):
		var level: Node = await _enter(ctx, EVIE, Vector2(4360, FLOOR))
		var yard: SearchlightYard = _yard(level, 2)
		var at: float = yard.global_position.x
		var seen: Array[int] = [0]
		yard.seen.connect(func() -> void: seen[0] += 1)
		await ctx.physics_frames(phase)
		ctx.check(await _wait_for_gap(ctx, yard, 40.0, 100.0), "There should be a gap to the crate")
		await _stop_at(ctx, level, at + 120.0)
		ctx.check(await _wait_for_gap(ctx, yard, 124.0, 300.0), "There should be a gap to the slide")
		await _run_to(ctx, level, at + 166.0)
		await ctx.tap_key(KEY_L)
		await _stop_at(ctx, level, at + 306.0)
		ctx.check(seen[0] == 0, "Evie should slide below the light (%d)" % phase)
		while _who(level).name != &"Gigi":
			await ctx.tap_key(KEY_Q)
			await ctx.physics_frames(13)
		ctx.check(await _wait_for_gap(ctx, yard, 330.0, 478.0), "There should be a gap to the pit")
		await _run_to(ctx, level, at + 376.0)
		await ctx.tap_key(KEY_L)
		await _run_to(ctx, level, at + 474.0)
		_let_go(ctx)
		ctx.check(seen[0] == 0, "Gigi should dash below the light (%d)" % phase)
		ctx.check(_who(level).global_position.x > at + 450.0 and _who(level).get_health().health == _who(level).get_health().max_health, "and over the pit (at %s)" % _who(level).global_position)


func test_lucy_and_hush_cross_the_third_yard(ctx: TestContext) -> void:
	for phase in range(0, 160, 32):
		var level: Node = await _enter(ctx, LUCY, Vector2(4840, FLOOR))
		var yard: SearchlightYard = _yard(level, 3)
		var at: float = yard.global_position.x
		var seen: Array[int] = [0]
		yard.seen.connect(func() -> void: seen[0] += 1)
		await ctx.physics_frames(phase)
		await _stop_at(ctx, level, at + 76.0)
		ctx.check(await _wait_for_gap(ctx, yard, 76.0, 130.0), "There should be a gap to the swing")
		await _swing(ctx, level, yard, 102.0, 18)
		ctx.check(seen[0] == 0, "Lucy should swing over the light (%d)" % phase)
		ctx.check(yard.is_hidden(_who(level)), "and get behind the crate (at %.0f)" % (_who(level).global_position.x - at))
		while _who(level).name != &"Hush":
			await ctx.tap_key(KEY_E)
			await ctx.physics_frames(13)
		await _stop_at(ctx, level, at + 328.0)
		var left: float = await _slip_past(ctx, level, yard, "LowRight", 330.0, 446.0, 456.0)
		ctx.check(left >= 0.5, "with time in hand (%.2f s, %d)" % [left, phase])
		ctx.check(seen[0] == 0, "Nobody should have seen her (%d)" % phase)
		var gate: ArenaGate = level.get_node("LampGate")
		ctx.check(gate.is_closed(), "The gate should wait for the lamps")
		await ctx.physics_frames(140)
		ctx.check(not gate.is_closed() and yard.get_lamps().all(func(lamp: Searchlight) -> bool: return not lamp.is_lit()), "All lamps should be out and the gate open")
		_let_go(ctx)


## Over the strip of light and behind the second crate.
func _swing(ctx: TestContext, level: Node, yard: SearchlightYard, edge: float, wait: int) -> void:
	var at: float = yard.global_position.x
	await _run_to(ctx, level, at + edge)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(wait)
	ctx.press_key(KEY_L)
	for i in 120:
		await ctx.physics_frames(1)
		if _who(level).global_position.x > at + 238.0:
			break
	ctx.release_key(KEY_L)
	ctx.release_key(KEY_SPACE)
	for i in 90:
		await ctx.physics_frames(1)
		if _who(level).global_position.x > at + 300.0:
			ctx.release_key(KEY_D)
		if _who(level).global_position.x > at + 322.0:
			ctx.press_key(KEY_A)
		else:
			ctx.release_key(KEY_A)
		if _who(level).is_on_floor():
			break
	_let_go(ctx)


func test_a_lamp_sees_her_in_its_light_and_nowhere_else(ctx: TestContext) -> void:
	var level: Node = await _enter(ctx, HUSH, Vector2(3880, FLOOR))
	var yard: SearchlightYard = _yard(level, 1)
	var low: Searchlight = yard.get_node("LowLeft")
	var high: Searchlight = yard.get_node("HighLeft")
	ctx.check(low.sees(_box(yard, 208.0)), "In the middle of it")
	ctx.check(not low.sees(_box(yard, 262.0)), "but not beside it")
	ctx.check(not low.sees(_box(yard, 154.0)), "on either side")
	for later: float in [0.0, 0.4, 0.8, 1.2, 1.6]:
		var beam: PackedVector2Array = high.get_beam(later)
		for point in beam:
			ctx.check(point.y <= FLOOR + 0.5, "The light should end at the ground")
		for x in range(50, 470, 10):
			var box: Rect2 = _box(yard, x)
			var inside: bool = Geometry2D.is_point_in_polygon(box.get_center(), beam)
			ctx.check(not inside or high.sees(box, later), "Whoever stands in the drawn light is seen")


## She is put back there, so nothing may ever see her there.
func test_every_start_is_always_dark(ctx: TestContext) -> void:
	var level: Node = await _enter(ctx, HUSH, Vector2(3880, FLOOR))
	for n: int in [1, 2, 3]:
		var yard: SearchlightYard = _yard(level, n)
		for lamp in yard.get_lamps():
			for step in 60:
				for x in range(0, int(yard.start_width) + 1, 8):
					if lamp.sees(_box(yard, x), step * 0.05):
						ctx.check(false, "%s in yard %d reaches the start at %d" % [lamp.name, n, x])
						return
	ctx.check(true, "")


func test_being_seen_costs_time_not_health(ctx: TestContext) -> void:
	var level: Node = await _enter(ctx, HUSH, Vector2(3880, FLOOR))
	var yard: SearchlightYard = _yard(level, 1)
	var seen: Array[int] = [0]
	yard.seen.connect(func() -> void: seen[0] += 1)
	_who(level).arrive_at(Vector2(4048, FLOOR - 21), 0.0)
	await ctx.physics_frames(8)
	ctx.check(seen[0] == 0, "A moment in the light should be forgiven")
	for i in 60:
		if seen[0] > 0:
			break
		await ctx.physics_frames(1)
	ctx.check(seen[0] == 1, "then the alarm sounds")
	await ctx.physics_frames(30)
	ctx.check(absf(_who(level).global_position.x - 3880.0) < 4.0, "She should be back at the start (at %s)" % _who(level).global_position)
	ctx.check(_who(level).get_health().health == _who(level).get_health().max_health, "unhurt")
	await ctx.physics_frames(300)
	ctx.check(seen[0] == 1, "and nothing should see her there")


func test_a_crate_hides_her_and_does_not_last(ctx: TestContext) -> void:
	var level: Node = await _enter(ctx, HUSH, Vector2(3880, FLOOR))
	var yard: SearchlightYard = _yard(level, 1)
	var cover: LiftingCover = yard.get_node("Cover1")
	await ctx.physics_frames(300)
	ctx.check(cover.is_down() and cover.get_time_left() == cover.hold_time, "It should wait until she gets there")
	_who(level).arrive_at(Vector2(3976, FLOOR - 21), 0.0)
	await ctx.physics_frames(220)
	ctx.check(cover.is_down() and absf(_who(level).global_position.x - 3976.0) < 2.0, "Nobody should see her behind it, whatever passes")
	await ctx.physics_frames(30)
	ctx.check(not cover.is_down(), "After four seconds it should go")
	await ctx.physics_frames(180)
	ctx.check(absf(_who(level).global_position.x - 3880.0) < 4.0, "Then the lamps find her (at %s)" % _who(level).global_position)
	await ctx.physics_frames(60)
	ctx.check(cover.is_down(), "and the crate comes back down")


func test_silence_puts_out_low_lamps_only(ctx: TestContext) -> void:
	var level: Node = await _enter(ctx, HUSH, Vector2(3980, FLOOR))
	var yard: SearchlightYard = _yard(level, 1)
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(15)
	ctx.check(not (yard.get_node("LowLeft") as Searchlight).is_lit(), "The low lamp should be dark")
	ctx.check((yard.get_node("HighLeft") as Searchlight).is_lit() and (yard.get_node("HighRight") as Searchlight).is_lit(), "The high ones are out of her reach")
	await ctx.physics_frames(120)
	ctx.check((yard.get_node("LowLeft") as Searchlight).is_lit(), "and it should come back on")


## Without her own move, no sister gets through the steady lights: not even at a run or with the farthest jump.
func test_the_steady_lights_stop_everyone_else(ctx: TestContext) -> void:
	# yard, from, to beat, who it is for
	for place: Array in [[1, 140.0, 252.0, HUSH], [2, 140.0, 290.0, EVIE], [2, 330.0, 464.0, GIGI], [3, 84.0, 300.0, LUCY]]:
		for index: int in [GIGI, EVIE, LUCY, HUSH]:
			if index == place[3]:
				continue
			for jump: float in [0.0, 20.0, 34.0]:
				var level: Node = await _enter(ctx, index, Vector2(3880, FLOOR))
				var yard: SearchlightYard = _yard(level, place[0])
				var ended: Array[bool] = [false]
				yard.seen.connect(func() -> void: ended[0] = true)
				for lamp in yard.get_lamps():
					if lamp.aim != lamp.aim_end:
						lamp.go_out()
				var at: float = yard.global_position.x
				_who(level).arrive_at(Vector2(at + place[1], FLOOR - 21), 0.0)
				await ctx.physics_frames(4)
				ctx.press_key(KEY_D)
				await ctx.physics_frames(int(jump))
				if jump > 0.0:
					ctx.press_key(KEY_SPACE)
				for i in 130:
					await ctx.physics_frames(1)
					if index == LUCY and i == 20:
						ctx.release_key(KEY_SPACE)
					elif index == LUCY and i == 21:
						ctx.press_key(KEY_SPACE)
					elif i == 4 and index == GIGI:
						ctx.press_key(KEY_L)
					if ended[0] or _who(level).global_position.y > 230.0 or _who(level).global_position.x > at + place[2]:
						break
				ctx.check(ended[0] or _who(level).global_position.y > 230.0, "%s should not get past yard %d's light at %.0f, jumping %.0f frames in" % [_who(level).name, place[0], place[1], jump])
				_let_go(ctx)
				await ctx.physics_frames(3)


func test_a_knocked_out_sister_is_repaired_at_every_yard(ctx: TestContext) -> void:
	for n: int in [1, 2, 3]:
		var level: Node = await _enter(ctx, GIGI, Vector2(3880, FLOOR))
		var party: Party = level.get_node("Party")
		for index: int in [HUSH, EVIE, LUCY]:
			party.members[index].get_health().take_damage(99)
		_who(level).arrive_at(Vector2(_yard(level, n).global_position.x + 20.0, FLOOR - 21), 0.0)
		await ctx.physics_frames(4)
		await _stop_at(ctx, level, _yard(level, n).global_position.x + 40.0)
		await ctx.physics_frames(4)
		ctx.check(party.members.all(func(sister: Sister) -> bool: return not party.is_down(sister)), "Yard %d's post should bring everyone back" % n)
