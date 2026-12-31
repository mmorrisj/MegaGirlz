extends RefCounted
## Sunset Harbor's cargo hall: belts that drag her back to a press, played with
## real key presses. Positions are counted from each room's left edge.

const LEVEL: String = "res://scenes/levels/sunset_harbor.tscn"
const GIGI: int = 0
const EVIE: int = 1
const LUCY: int = 2


## The harbor with a sister standing at the start of room 1 or 2.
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
	_party(room).get_active().global_position = second.global_position + Vector2(440, 170)
	await ctx.physics_frames(5)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(80)
	ctx.release_key(KEY_D)
	ctx.check((level.get_node("CheckpointPier") as Checkpoint).is_lit(), "and the pier's as she leaves the hall (at %.0f)" % _x(second))
	ctx.check(level.get_node("RoomCamera").current_room.name == "Pier", "with the screen on the pier")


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
	for number in [1, 2]:
		var here: CargoRoom = room.get_parent().get_node("CargoRoom%d" % number)
		var limits: CameraRoom = room.get_parent().get_node("RoomCamera/CargoHall%d" % number)
		ctx.check(limits.camera_right - limits.camera_left == 480 and limits.camera_left == int(here.global_position.x), "Room %d should be one screen" % number)
	ctx.check(camera.limit_left == 2080 and camera.limit_right == 2560, "The camera should hold still on the first")
