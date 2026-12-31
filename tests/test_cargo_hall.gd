extends RefCounted
## Sunset Harbor's cargo hall: belts that drag her back to a press, played with
## real key presses. Positions are counted from each room's left edge.

const LEVEL: String = "res://scenes/levels/sunset_harbor.tscn"
const GIGI: int = 0
const EVIE: int = 1
const LUCY: int = 2


## The harbor with a sister standing at the start of a room.
func _enter(ctx: TestContext, number: int, who: int) -> CargoRoom:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(10)
	for i in who:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(20)
	var room: CargoRoom = level.get_node("CargoRoom%d" % number)
	_party(room).get_active().arrive_at(room.start.global_position, 0.0)
	await ctx.physics_frames(15)
	return room


func _party(room: CargoRoom) -> Party:
	return room.party


func _x(room: CargoRoom) -> float:
	return room.party.get_active().global_position.x - room.global_position.x


func _health(room: CargoRoom) -> int:
	return room.party.get_active().get_health().health


## Holds right until she is past `x`, hopping crates and the way out. False if
## it takes too long or she is caught.
func _run_to(ctx: TestContext, room: CargoRoom, x: float, seconds: float = 12.0) -> bool:
	var health: int = _health(room)
	var held: int = 0
	ctx.press_key(KEY_D)
	for i in int(seconds * 60.0):
		await ctx.physics_frames(1)
		if _x(room) >= x or _health(room) < health:
			break
		if held > 0:
			held -= 1
			if held == 0:
				ctx.release_key(KEY_SPACE)
		elif room.party.get_active().is_on_floor() and _should_jump(room):
			ctx.press_key(KEY_SPACE)
			held = 24
	if held > 0:
		ctx.release_key(KEY_SPACE)
	ctx.release_key(KEY_D)
	return _x(room) >= x and _health(room) == health


func _should_jump(room: CargoRoom) -> bool:
	var x: float = _x(room)
	if x > 392.0 and x < 420.0:
		return true
	if room.chute:
		for crate in room.chute.get_crates():
			var ahead: float = crate.global_position.x - room.global_position.x - x
			if ahead > 0.0 and ahead < 36.0:
				return true
	return false


func test_each_sister_can_cross_the_first_room_unhurt(ctx: TestContext) -> void:
	for who in 3:
		# Whatever the crates are doing when she drops in.
		for wait in [0, 40, 80, 120]:
			var room: CargoRoom = await _enter(ctx, 1, who)
			await ctx.physics_frames(wait)
			var full: int = _health(room)
			var across: bool = await _run_to(ctx, room, 440.0)
			ctx.check(across and _health(room) == full, "Sister %d should cross after %d frames (got to %.0f)" % [who, wait, _x(room)])


func test_evie_then_gigi_cross_the_second_room(ctx: TestContext) -> void:
	# How long the swap takes her, in frames.
	for slow in [0, 45]:
		var room: CargoRoom = await _enter(ctx, 2, EVIE)
		var full: int = _health(room)
		ctx.check(await _run_to(ctx, room, 150.0), "She should get to the gate")
		ctx.press_key(KEY_D)
		await ctx.tap_key(KEY_L)
		await ctx.physics_frames(35)
		var gate: SlideDuct = room.get_obstacles().get_node("Gate")
		ctx.check(gate.is_lifted(), "The slide should take her under the gate, against the belt (at %.0f)" % _x(room))
		ctx.release_key(KEY_D)
		await ctx.physics_frames(slow)
		await ctx.tap_key(KEY_Q)
		var spare: float = (_x(room) - room.press.size.x) / 70.0
		ctx.check(spare > 1.0, "She should have over a second in hand after swapping (%.1f s)" % spare)
		ctx.check(await _run_to(ctx, room, 312.0), "Gigi should get to the wall of light")
		ctx.press_key(KEY_D)
		await ctx.tap_key(KEY_L)
		await ctx.physics_frames(20)
		ctx.release_key(KEY_D)
		var wall: EnergyBarrier = room.get_obstacles().get_node("Barrier")
		ctx.check(not wall.is_solid(), "Her dash should break it")
		ctx.check(await _run_to(ctx, room, 440.0), "and the way out should be open (got to %.0f)" % _x(room))
		ctx.check(_party(room).get_active().name == "Gigi" and _health(room) == full, "Nobody should be hurt")


func test_the_marked_places_need_their_sister(ctx: TestContext) -> void:
	for who in [GIGI, LUCY]:
		var room: CargoRoom = await _enter(ctx, 2, who)
		_try_everything(ctx)
		var best: float = 0.0
		for i in 240:
			await ctx.physics_frames(1)
			best = maxf(best, _x(room))
		ctx.check(best < 200.0, "The gate should stop sister %d (got to %.0f)" % [who, best])
		await _let_go(ctx)
	for who in [EVIE, LUCY]:
		var room: CargoRoom = await _enter(ctx, 2, who)
		room.get_obstacles().get_node("Gate").queue_free()
		_try_everything(ctx)
		var best: float = 0.0
		for i in 300:
			await ctx.physics_frames(1)
			best = maxf(best, _x(room))
		ctx.check(best < 336.0 and best > 300.0, "The wall of light should stop sister %d (got to %.0f)" % [who, best])
		await _let_go(ctx)


var _mashing: bool = false


## Holds right and presses jump and ability over and over, until _let_go().
func _try_everything(ctx: TestContext) -> void:
	_mashing = true
	ctx.press_key(KEY_D)
	while _mashing:
		await ctx.tap_key(KEY_SPACE, 20)
		await ctx.tap_key(KEY_SPACE, 10)
		await ctx.tap_key(KEY_L)
		await ctx.physics_frames(12)


func _let_go(ctx: TestContext) -> void:
	_mashing = false
	await ctx.physics_frames(60)
	ctx.release_key(KEY_D)


func test_standing_still_ends_in_the_press(ctx: TestContext) -> void:
	for number in [1, 2]:
		var room: CargoRoom = await _enter(ctx, number, EVIE)
		var full: int = _health(room)
		var crates: Array = _crate_places(room)
		if number == 2:
			room.get_obstacles().get_node("Gate")._on_exit_reached(_party(room).get_active())
			room.get_obstacles().get_node("Barrier")._break()
		_party(room).get_active().global_position = room.global_position + Vector2(180, 220)
		var frames: int = 0
		while _health(room) == full and frames < 300:
			await ctx.physics_frames(1)
			frames += 1
		ctx.check(frames < 120, "Room %d's belt should carry her in within 2 seconds (%d frames)" % [number, frames])
		ctx.check(_health(room) == full - 1, "It should cost 1 health")
		ctx.check(_party(room).get_active().global_position.distance_to(room.start.global_position) < 4.0, "and put her back on this room's ledge")
		if number == 1:
			var now: Array = _crate_places(room)
			ctx.check(now.size() == crates.size(), "The crates should start over (%s, first %s)" % [now, crates])
		else:
			ctx.check(not (room.get_obstacles().get_node("Gate") as SlideDuct).is_lifted(), "The gate should be down again")
			ctx.check((room.get_obstacles().get_node("Barrier") as EnergyBarrier).is_solid(), "and the wall lit again")
		await ctx.physics_frames(60)
		ctx.check(_health(room) == full - 1 and _party(room).get_active().is_on_floor(), "She should be safe there")


func _crate_places(room: CargoRoom) -> Array:
	return room.chute.get_crates().map(func(crate: BeltCrate) -> int: return int(crate.position.x)) if room.chute else []


func test_hopping_does_not_beat_the_belt(ctx: TestContext) -> void:
	var reached: Array[float] = []
	for hop in [false, true]:
		var room: CargoRoom = await _enter(ctx, 1, GIGI)
		room.remove_child(room.chute)
		_party(room).get_active().global_position = room.global_position + Vector2(130, 220)
		await ctx.physics_frames(3)
		var from: float = _x(room)
		ctx.press_key(KEY_D)
		for i in 120:
			if hop and _party(room).get_active().is_on_floor():
				ctx.press_key(KEY_SPACE)
			elif hop and _party(room).get_active().velocity.y > 0.0:
				ctx.release_key(KEY_SPACE)
			await ctx.physics_frames(1)
		ctx.release_key(KEY_D)
		ctx.release_key(KEY_SPACE)
		reached.append(_x(room) - from)
	ctx.check(absf(reached[0] - 140.0) < 8.0, "Two seconds of running should gain about 140 px (%.0f)" % reached[0])
	ctx.check(absf(reached[1] - reached[0]) < 8.0, "and hopping no more (%.0f)" % reached[1])


func test_the_pull_ends_on_solid_ground_and_survives_a_swap(ctx: TestContext) -> void:
	var room: CargoRoom = await _enter(ctx, 1, GIGI)
	room.remove_child(room.chute)
	_party(room).get_active().global_position = room.global_position + Vector2(300, 220)
	await ctx.physics_frames(5)
	await ctx.tap_key(KEY_SPACE, 6)
	await ctx.tap_key(KEY_E)
	var from: float = _x(room)
	await ctx.physics_frames(6)
	ctx.check(not _party(room).get_active().is_on_floor() and _x(room) < from - 5.0, "The next one should be pulled in the air too (%.1f)" % (_x(room) - from))
	_party(room).get_active().global_position = room.global_position + Vector2(440, 160)
	await ctx.physics_frames(30)
	from = _x(room)
	await ctx.tap_key(KEY_SPACE, 6)
	await ctx.physics_frames(40)
	ctx.check(absf(_x(room) - from) < 1.0, "On the way out nothing should pull her (%.1f)" % (_x(room) - from))


func test_a_crate_carries_her_and_never_comes_out_into_her(ctx: TestContext) -> void:
	var room: CargoRoom = await _enter(ctx, 1, GIGI)
	var crate: BeltCrate = room.chute.get_crates()[-1]
	_party(room).get_active().global_position = crate.global_position + Vector2(0, -46)
	await ctx.physics_frames(12)
	var apart: float = _party(room).get_active().global_position.x - crate.global_position.x
	await ctx.physics_frames(60)
	ctx.check(absf(_party(room).get_active().global_position.x - crate.global_position.x - apart) < 2.0, "She should ride along on top")
	_party(room).get_active().global_position = room.global_position + Vector2(400, 220)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(30)
	for i in 300:
		await ctx.physics_frames(1)
		for other in room.chute.get_crates():
			if other.position.x > -50.0 and other.position.x < -36.0:
				ctx.check(false, "No crate should come out while she stands at the flap")
				ctx.release_key(KEY_D)
				return
	ctx.release_key(KEY_D)


func test_a_wiped_team_comes_back_to_a_fresh_room(ctx: TestContext) -> void:
	var room: CargoRoom = await _enter(ctx, 2, EVIE)
	var party: Party = _party(room)
	# Past the repair post, as when she walks in.
	party.get_active().global_position = room.global_position + Vector2(56, 140)
	await ctx.physics_frames(5)
	room.get_obstacles().get_node("Barrier")._break()
	for sister in party.members:
		sister.get_health().take_damage(sister.get_health().max_health - 1)
	party.get_active().global_position = room.global_position + Vector2(110, 220)
	for i in 900:
		await ctx.physics_frames(1)
		if party.members.all(func(sister: Sister) -> bool: return sister.get_health().health == sister.get_health().max_health):
			break
		if party.get_active().is_on_floor() and party.get_active().process_mode != Node.PROCESS_MODE_DISABLED and party.get_active().global_position.y < 180.0:
			party.get_active().global_position = room.global_position + Vector2(110, 220)
	await ctx.physics_frames(30)
	ctx.check(party.get_active().get_health().health == party.get_active().get_health().max_health, "The team should be back at full health")
	ctx.check(_x(room) < 60.0 and party.get_active().is_on_floor(), "at the room's repair post (at %.0f)" % _x(room))
	ctx.check((room.get_obstacles().get_node("Barrier") as EnergyBarrier).is_solid(), "with the wall lit again")


func test_the_rooms_lead_into_each_other_and_to_the_pier(ctx: TestContext) -> void:
	var room: CargoRoom = await _enter(ctx, 1, GIGI)
	var level: Node = room.get_parent()
	ctx.check(await _run_to(ctx, room, 430.0), "She should get out of the first room")
	ctx.press_key(KEY_D)
	await ctx.tap_key(KEY_SPACE, 12)
	await ctx.physics_frames(110)
	ctx.release_key(KEY_D)
	var second: CargoRoom = level.get_node("CargoRoom2")
	ctx.check((second.get_node("RepairPost") as RepairPost).is_lit(), "The second room's post should light as she walks in (at %.0f)" % _x(second))
	for pair in [[second, "CargoRoom3/RepairPost", "CargoHall3"], [level.get_node("CargoRoom3"), "CargoRoom4/RepairPost", "CargoHall4"], [level.get_node("CargoRoom4"), "CheckpointPier", "Pier"]]:
		var from: CargoRoom = pair[0]
		_party(room).get_active().global_position = from.global_position + Vector2(450, 100)
		await ctx.physics_frames(30)
		ctx.press_key(KEY_D)
		await ctx.tap_key(KEY_SPACE, 12)
		await ctx.physics_frames(55 if pair[2] == "Pier" else 100)
		ctx.release_key(KEY_D)
		ctx.check((level.get_node(NodePath(pair[1])) as Checkpoint).is_lit(), "%s should light as she walks in (at %.0f)" % [pair[1], _x(room)])
		ctx.check(level.get_node("RoomCamera").current_room.name == pair[2], "with the screen on %s" % pair[2])


func test_silence_stops_a_belt_and_its_crates(ctx: TestContext) -> void:
	var room: CargoRoom = await _enter(ctx, 1, GIGI)
	var belt: ConveyorBelt = room.get_node("Belt")
	_party(room).get_active().global_position = room.global_position + Vector2(130, 220)
	(belt.get_node("Stoppable") as Stoppable).stop(0.5)
	await ctx.physics_frames(4)
	var from: float = _x(room)
	var crate: BeltCrate = room.chute.get_crates()[0]
	var crate_from: float = crate.position.x
	await ctx.physics_frames(20)
	ctx.check(absf(_x(room) - from) < 0.5 and is_equal_approx(crate.position.x, crate_from), "Both should stand still")
	await ctx.physics_frames(20)
	ctx.check(_x(room) < from - 5.0, "and then carry on")


func test_the_hall_stands_still_on_screen(ctx: TestContext) -> void:
	var room: CargoRoom = await _enter(ctx, 1, GIGI)
	var camera: Camera2D = room.get_parent().get_node("Camera2D")
	for number in [1, 2, 3, 4]:
		var here: CargoRoom = room.get_parent().get_node("CargoRoom%d" % number)
		var limits: CameraRoom = room.get_parent().get_node("RoomCamera/CargoHall%d" % number)
		ctx.check(limits.camera_right - limits.camera_left == 480 and limits.camera_left == int(here.global_position.x), "Room %d should be one screen" % number)
	ctx.check(camera.limit_left == 2080 and camera.limit_right == 2560, "The camera should hold still on the first")


## Lucy, off the belt: jumps, catches the hook when it glows, and lets go on
## the way up past it. True if she lands past `x`.
func _swing_to(ctx: TestContext, room: CargoRoom, x: float) -> bool:
	var lucy: Sister = _party(room).get_active()
	var hook: GrapplePoint = room.get_node("Hook")
	var rope: GrappleAbility = lucy.get_node("Grapple")
	var full: int = _health(room)
	ctx.press_key(KEY_D)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(12)
	for i in 30:
		if hook.is_highlighted():
			break
		await ctx.physics_frames(1)
	ctx.press_key(KEY_L)
	await ctx.physics_frames(2)
	ctx.release_key(KEY_SPACE)
	var caught: bool = rope.is_attached()
	for i in 150:
		await ctx.physics_frames(1)
		if not rope.is_attached() or (lucy.velocity.x > 40.0 and lucy.velocity.y < -20.0 and lucy.global_position.x > hook.global_position.x + 20.0):
			break
	ctx.release_key(KEY_L)
	await ctx.physics_frames(4)
	ctx.press_key(KEY_SPACE)
	for i in 90:
		await ctx.physics_frames(1)
		if _health(room) < full or (lucy.is_on_floor() and _x(room) > x):
			break
	ctx.release_key(KEY_SPACE)
	ctx.release_key(KEY_D)
	return caught and lucy.is_on_floor() and _x(room) > x and _health(room) == full


func _belt(room: CargoRoom) -> ConveyorBelt:
	return room.get_node("Belt")


## Evie, from the ledge.
func _hit_the_switch(ctx: TestContext, room: CargoRoom) -> void:
	await ctx.tap_key(KEY_J)
	for i in 40:
		if _belt(room).is_turned():
			return
		await ctx.physics_frames(1)


func test_evie_then_lucy_cross_the_third_room(ctx: TestContext) -> void:
	# How long she takes over the swap, in frames.
	for slow in [0, 90, 150]:
		var room: CargoRoom = await _enter(ctx, 3, EVIE)
		await _hit_the_switch(ctx, room)
		ctx.check(_belt(room).is_turned(), "Her star should turn the belt round from the ledge")
		await ctx.physics_frames(slow)
		await ctx.tap_key(KEY_E)
		ctx.check(await _run_to(ctx, room, 268.0), "The belt should take Lucy under the wall and on to its end")
		var spare: float = _belt(room)._turned_left
		ctx.check(await _swing_to(ctx, room, 432.0), "The hook should take her across the water (got to %.0f)" % _x(room))
		print("     room 3, %d frames late: %.1f s in hand" % [slow, spare])


func test_nobody_gets_through_the_third_room_without_the_switch(ctx: TestContext) -> void:
	for who in 3:
		var room: CargoRoom = await _enter(ctx, 3, who)
		_try_everything(ctx)
		var best: float = 0.0
		for i in 420:
			await ctx.physics_frames(1)
			best = maxf(best, _x(room))
		ctx.check(best < 250.0, "Sister %d should not get near the water (got to %.0f)" % [who, best])
		await _let_go(ctx)
	# Lucy at her best: past the wall, both jumps, and the rope held ready.
	for wait in [4, 10, 16, 22]:
		var room: CargoRoom = await _enter(ctx, 3, LUCY)
		var rope: GrappleAbility = _party(room).get_active().get_node("Grapple")
		_party(room).get_active().global_position = room.global_position + Vector2(200, 219)
		ctx.press_key(KEY_D)
		await ctx.tap_key(KEY_SPACE, 2 + wait)
		await ctx.tap_key(KEY_SPACE, wait)
		var caught: bool = false
		for i in 60:
			await ctx.tap_key(KEY_L)
			caught = caught or rope.is_attached()
		ctx.release_key(KEY_D)
		ctx.check(not caught, "The hook should be out of her reach until the belt turns")


func test_only_lucy_gets_over_the_water(ctx: TestContext) -> void:
	for who in [GIGI, EVIE]:
		var room: CargoRoom = await _enter(ctx, 3, who)
		_belt(room).turned_time = 60.0
		_belt(room).turn()
		_try_everything(ctx)
		var landed: bool = false
		for i in 420:
			await ctx.physics_frames(1)
			landed = landed or (_x(room) > 420.0 and _party(room).get_active().is_on_floor())
		ctx.check(not landed, "Sister %d should not get to the way out" % who)
		await _let_go(ctx)


func test_the_belt_warns_and_turns_back_and_can_be_turned_again(ctx: TestContext) -> void:
	var room: CargoRoom = await _enter(ctx, 3, EVIE)
	var belt: ConveyorBelt = _belt(room)
	var warned: Array[int] = []
	belt.warned.connect(func() -> void: warned.append(Engine.get_physics_frames()))
	await _hit_the_switch(ctx, room)
	var from: int = Engine.get_physics_frames()
	while belt.is_turned() and Engine.get_physics_frames() - from < 400:
		await ctx.physics_frames(1)
	var turned: int = Engine.get_physics_frames() - from
	ctx.check(absi(turned - 300) < 5 and is_equal_approx(belt.speed, -230.0), "It should run ahead for 5 seconds (%d frames)" % turned)
	ctx.check(warned.size() == 1 and absi(warned[0] - from - 240) < 5, "and warn once, a second before")
	await ctx.physics_frames(5)
	await _hit_the_switch(ctx, room)
	ctx.check(belt.is_turned(), "Another star should turn it again")
	# Too late: she stands on the belt as it turns back.
	var full: int = _health(room)
	belt._turned_left = 0.3
	_party(room).get_active().global_position = room.global_position + Vector2(200, 220)
	await ctx.physics_frames(120)
	ctx.check(_health(room) == full - 1 and not belt.is_turned(), "Whoever is on it then should end in the press")


func test_the_water_costs_one_and_starts_the_room_over(ctx: TestContext) -> void:
	for number in [3, 4]:
		var room: CargoRoom = await _enter(ctx, number, LUCY)
		var full: int = _health(room)
		if number == 3:
			_belt(room).turn()
		else:
			room.get_obstacles().get_node("Barrier")._break()
		_party(room).get_active().global_position = room.global_position + Vector2(416 if number == 4 else 380, 190)
		await ctx.physics_frames(60)
		ctx.check(_health(room) == full - 1, "Room %d's water should cost 1 health" % number)
		ctx.check(_party(room).get_active().global_position.distance_to(room.start.global_position) < 4.0, "and put her back on its ledge")
		if number == 3:
			ctx.check(not _belt(room).is_turned(), "with the belt running back again")
			await ctx.tap_key(KEY_Q)
			await ctx.physics_frames(15)
			await _hit_the_switch(ctx, room)
			ctx.check(_belt(room).is_turned(), "and the switch ready again")
		else:
			ctx.check((room.get_obstacles().get_node("Barrier") as EnergyBarrier).is_solid(), "with the wall lit again")


func test_lucy_then_gigi_cross_the_last_room_and_it_all_stops(ctx: TestContext) -> void:
	for late in [0, 300]:
		var room: CargoRoom = await _enter(ctx, 4, LUCY)
		var hall: CargoHall = room.get_parent().get_node("CargoHall")
		ctx.check(await _run_to(ctx, room, 172.0), "She should get past the wall")
		for i in late:
			# Holding her place on it while it speeds up.
			if _x(room) < 175.0:
				ctx.press_key(KEY_D)
			elif _x(room) > 180.0:
				ctx.release_key(KEY_D)
			await ctx.physics_frames(1)
		print("     room 4: the belt runs at %.0f as she jumps" % _belt(room).speed)
		ctx.check(await _swing_to(ctx, room, 272.0), "The hook should take her to the upper belt (got to %.0f)" % _x(room))
		ctx.check(_party(room).get_active().global_position.y < 110.0, "She should stand on top")
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(30)
		ctx.check(_x(room) < 320.0 and _party(room).get_active().is_on_floor(), "The wall of light should hold her there, unhurt")
		var full: int = _health(room)
		ctx.press_key(KEY_D)
		await ctx.tap_key(KEY_L)
		for i in 90:
			await ctx.physics_frames(1)
			if _x(room) > 445.0:
				break
		ctx.release_key(KEY_D)
		await ctx.physics_frames(10)
		ctx.check(_x(room) > 432.0 and _health(room) == full, "Gigi's dash should take her out (got to %.0f)" % _x(room))
		ctx.check(hall.is_finished(), "and the hall should stop")
		for number in [1, 2, 3, 4]:
			var other: CargoRoom = room.get_parent().get_node("CargoRoom%d" % number)
			ctx.check(is_zero_approx(_belt(other).get_speed()) and not other.is_humming(), "Room %d should stand still, silent" % number)


func test_the_upper_belt_needs_lucy_and_its_wall_gigi(ctx: TestContext) -> void:
	for who in [GIGI, EVIE]:
		var room: CargoRoom = await _enter(ctx, 4, who)
		_try_everything(ctx)
		var top: float = 999.0
		for i in 420:
			await ctx.physics_frames(1)
			if _x(room) > 180.0:
				top = minf(top, _party(room).get_active().global_position.y)
		ctx.check(top > 110.0, "Sister %d should not get up there (highest %.0f)" % [who, top])
		await _let_go(ctx)
	for who in [EVIE, LUCY]:
		var room: CargoRoom = await _enter(ctx, 4, who)
		_party(room).get_active().global_position = room.global_position + Vector2(285, 95)
		_try_everything(ctx)
		var best: float = 0.0
		for i in 240:
			await ctx.physics_frames(1)
			best = maxf(best, _x(room))
		ctx.check(best < 322.0, "The wall of light should stop sister %d (got to %.0f)" % [who, best])
		await _let_go(ctx)


func test_the_last_belt_waits_for_her_and_then_speeds_up(ctx: TestContext) -> void:
	var room: CargoRoom = await _enter(ctx, 4, GIGI)
	await ctx.physics_frames(120)
	ctx.check(is_equal_approx(_belt(room).speed, -60.0), "While she stands on the ledge it should run slowly")
	ctx.check(room.is_humming() and not (room.get_parent().get_node("CargoRoom1") as CargoRoom).is_humming(), "Only her own room should hum")
	await _run_to(ctx, room, 175.0)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(370)
	ctx.check(is_equal_approx(_belt(room).speed, -120.0), "Once she is on it, it should get faster (%.0f)" % _belt(room).speed)
	ctx.release_key(KEY_D)
	await ctx.physics_frames(120)
	ctx.check(is_equal_approx(_belt(room).speed, -60.0), "and start over after a miss (%.0f)" % _belt(room).speed)


func test_the_hearts_are_a_detour_and_can_be_reached(ctx: TestContext) -> void:
	var room: CargoRoom = await _enter(ctx, 1, GIGI)
	var gigi: Sister = _party(room).get_active()
	gigi.get_health().take_damage(1)
	var hurt: int = _health(room)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(45)
	ctx.release_key(KEY_D)
	for i in 90:
		await ctx.physics_frames(1)
		if _health(room) > hurt:
			break
	ctx.check(_health(room) == hurt + 1, "The belt should bring her to the heart before the press")
	ctx.check(await _run_to(ctx, room, 200.0), "with time to run on")


func test_a_low_swing_takes_the_heart_over_the_water(ctx: TestContext) -> void:
	var room: CargoRoom = await _enter(ctx, 3, LUCY)
	var lucy: Sister = _party(room).get_active()
	lucy.get_health().take_damage(1)
	var hurt: int = _health(room)
	_belt(room).turn()
	lucy.global_position = room.global_position + Vector2(210, 219)
	ctx.press_key(KEY_D)
	for i in 60:
		if _x(room) >= 288.0:
			break
		await ctx.physics_frames(1)
	await ctx.tap_key(KEY_SPACE, 4)
	await ctx.physics_frames(10)
	ctx.press_key(KEY_L)
	for i in 100:
		await ctx.physics_frames(1)
		if _x(room) > 395.0 and lucy.velocity.y < -20.0:
			break
	ctx.release_key(KEY_L)
	await ctx.physics_frames(4)
	await ctx.tap_key(KEY_SPACE, 30)
	await ctx.physics_frames(20)
	ctx.release_key(KEY_D)
	ctx.check(_health(room) == hurt + 1, "She should pick the heart up")
	ctx.check(_x(room) > 420.0 and lucy.is_on_floor(), "and still get out (at %.0f)" % _x(room))
