extends RefCounted
## The Night Watch: what it does, and that each sister can beat it alone with
## real buttons. Their answers are in test_night_watch_answers.gd.

const State := NightWatch.State


func _check_win(ctx: TestContext, index: int) -> void:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, index, 5850, true)
	var answers: Array[StringName] = []
	pilot.boss.weak_point_hit.connect(func(attack: StringName) -> void: answers.append(attack))
	(pilot.level.get_node("BossArena") as BossArena)._on_trigger_body_entered(pilot.who())
	var won: bool = await pilot.win()
	ctx.check(won, "%s should win alone (it has lost %d, she is at %s)" % [pilot.who().name, pilot.lost(), pilot.who().global_position])
	ctx.check(answers.is_empty(), "and without an answer (%s)" % [answers])


func test_gigi_wins_alone(ctx: TestContext) -> void:
	await _check_win(ctx, 0)


func test_evie_wins_alone(ctx: TestContext) -> void:
	await _check_win(ctx, 1)


func test_lucy_wins_alone(ctx: TestContext) -> void:
	await _check_win(ctx, 2)


func test_hush_wins_alone(ctx: TestContext) -> void:
	await _check_win(ctx, 3)


## Nobody has to wait for an opening, and no place is safe for good.
func _check_standing_still(ctx: TestContext, from: int) -> void:
	for x: float in range(from, 6168, 80):
		var pilot: WatchPilot = await WatchPilot.enter(ctx, 3, x, true)
		var hurt: Array[int] = [0]
		pilot.who().hurt.connect(func() -> void: hurt[0] += 1)
		pilot.boss.start_fight()
		for i in 2400:
			if hurt[0] > 0:
				break
			await ctx.physics_frames(1)
		ctx.check(hurt[0] > 0, "Standing still at %.0f should not be safe" % x)
		ctx.check(pilot.lost() == 0, "nor win anything")


func test_no_place_is_safe_for_good(ctx: TestContext) -> void:
	await _check_standing_still(ctx, 5796)


func test_no_place_between_those_is_safe_either(ctx: TestContext) -> void:
	await _check_standing_still(ctx, 5836)


func test_behind_a_crate_is_not_safe_for_good(ctx: TestContext) -> void:
	await _check_standing_still(ctx, 5896)  # both crates are among these


func test_being_seen_starts_a_charge_into_the_crate(ctx: TestContext) -> void:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, 0, 5940)
	var boss: NightWatch = pilot.boss
	boss.start_fight()
	ctx.check(await pilot.until(State.LOCK), "The light should find her")
	ctx.check(not pilot.who().get_health().is_dead() and pilot.who().get_health().health == 4, "Being seen costs nothing by itself")
	var warned: int = 0
	while boss.state == State.LOCK:
		pilot.go_to(5896)
		warned += 1
		await ctx.physics_frames(1)
	pilot.let_go()
	ctx.check(absf(warned / 60.0 - boss.lock_time) < 0.06, "It should warn for %.1f s (%d frames)" % [boss.lock_time, warned])
	ctx.check(await pilot.until(State.DIZZY), "It should run into the crate")
	ctx.check(boss._state_left > boss.crate_dizzy_time - 0.1, "and be dizzy for long")
	ctx.check(not boss.crates[0].is_down() and boss.crates[1].is_down(), "That crate goes up, the other stays")
	ctx.check(await pilot.until(State.SEARCH), "It should get up again")
	await ctx.physics_frames(90)
	ctx.check(boss.crates[0].is_down(), "and the crate should be back")


func test_missing_her_it_runs_on_to_the_wall(ctx: TestContext) -> void:
	for angry: bool in [false, true]:
		var pilot: WatchPilot = await WatchPilot.enter(ctx, 0, 5970)
		var boss: NightWatch = pilot.boss
		if angry:
			boss.get_health().take_damage(12)
		var charges: Array[int] = [0]
		boss.charged.connect(func() -> void: charges[0] += 1)
		boss.start_fight()
		await pilot.until(State.LOCK)
		ctx.check(absf(boss._state_left - (boss.angry_lock_time if angry else boss.lock_time)) < 0.05, "Its warning should fit its mood")
		await pilot.until(State.DIZZY)
		ctx.check(charges[0] == (2 if angry else 1), "It should charge %d times (%d)" % [2 if angry else 1, charges[0]])
		ctx.check(boss._state_left <= boss.wall_dizzy_time and boss._at_wall(), "then be dizzy for a moment, at the wall")
		ctx.check(boss.crates[0].is_down() and boss.crates[1].is_down(), "Both crates should still be there")


## Worked out here on its own: does a crate stand between the lamp and her?
func _is_shaded(boss: NightWatch, point: Vector2) -> bool:
	var lamp: Vector2 = (boss.get_node("Lamp") as Node2D).global_position
	for crate in boss.crates:
		if crate.is_down() and (crate.get_box().grow(0.5).has_point(point) or _crosses(lamp, point, crate.get_box())):
			return true
	return false


func _crosses(from: Vector2, to: Vector2, box: Rect2) -> bool:
	for i in 400:
		if box.has_point(from.lerp(to, i / 400.0)):
			return true
	return false


func _flare_from(ctx: TestContext, pilot: WatchPilot, side: int) -> void:
	var boss: NightWatch = pilot.boss
	boss.start_fight()
	boss.global_position.x = boss.hall.position.x + boss.wall_margin if side < 0 else boss.hall.end.x - boss.wall_margin
	boss._set_facing(side)
	boss._start_flare()
	boss._follow_lens()
	await ctx.physics_frames(2)


func test_what_is_drawn_dark_is_safe_and_the_light_burns(ctx: TestContext) -> void:
	for side: int in [-1, 1]:
		var pilot: WatchPilot = await WatchPilot.enter(ctx, 3, 5850)
		await _flare_from(ctx, pilot, side)
		var flare: WatchFlare = pilot.boss.get_node("Flare")
		var shaded: int = 0
		for x in range(5790, 6170, 3):
			var box := Rect2(x - 6.0, 168.0, 12.0, 40.0)
			var dark: bool = _is_shaded(pilot.boss, Vector2(x, 188)) and _is_shaded(pilot.boss, Vector2(x, 176))
			shaded += int(dark)
			ctx.check(flare.is_safe(box) == dark, "At %d she should be %s" % [x, "safe" if dark else "burned"])
		ctx.check(shaded > 30 and shaded < 100, "There should be shadow and light (%d)" % shaded)


func test_the_flare_costs_one_health_in_the_light_only(ctx: TestContext) -> void:
	for spot: Array in [[5970.0, 1], [5896.0, 0], [5860.0, 0]]:
		var pilot: WatchPilot = await WatchPilot.enter(ctx, 3, spot[0], true)
		await _flare_from(ctx, pilot, 1)
		await pilot.until(State.DIZZY)
		await ctx.physics_frames(5)
		ctx.check(4 - pilot.who().get_health().health == spot[1], "At %.0f the flare should cost %d" % spot)
		ctx.check(pilot.boss._state_left > 1.0, "and its lamp has to cool")


func test_a_shadow_is_always_near_enough(ctx: TestContext) -> void:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, 3, 5850)
	var boss: NightWatch = pilot.boss
	for side: int in [-1, 1]:
		await _flare_from(ctx, pilot, side)
		var flare: WatchFlare = boss.get_node("Flare")
		for x in range(5790, 6170, 4):
			var nearest: float = INF
			for to in range(5790, 6170, 4):
				if flare.is_safe(Rect2(to - 6.0, 168.0, 12.0, 40.0)):
					nearest = minf(nearest, absf(to - x))
			ctx.check(nearest / 140.0 + 0.35 < boss.angry_flare_time, "From %d a shadow is %.0f px away" % [x, nearest])


func test_it_waits_asleep_and_starts_with_the_gates(ctx: TestContext) -> void:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, 0, 5730)
	(pilot.level.get_node("BossArena/Trigger") as Area2D).monitoring = true
	ctx.check(not pilot.boss.get_node("Hurtbox").receive_hit(1, Vector2.ZERO), "Asleep, it should ignore hits")
	var arena: BossArena = pilot.level.get_node("BossArena")
	pilot.hold(KEY_D, true)
	for i in 300:
		if arena.state == BossArena.State.FIGHTING:
			break
		await ctx.physics_frames(1)
	pilot.let_go()
	ctx.check(await pilot.until(State.SEARCH), "Walking in should wake it")
	ctx.check(arena.get_node("LeftGate").is_closed() and arena.get_node("RightGate").is_closed(), "behind closed gates")
	var room: CameraRoom = (pilot.level.get_node("RoomCamera") as RoomCamera).current_room
	ctx.check(room.camera_right - room.camera_left == 480, "on one fixed screen")


func test_losing_starts_over_at_the_repair_post(ctx: TestContext) -> void:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, 0, 5345)
	pilot.hold(KEY_D, true)
	await ctx.physics_frames(40)
	pilot.let_go()
	await pilot.place(5940)
	(pilot.level.get_node("BossArena") as BossArena)._on_trigger_body_entered(pilot.who())
	await pilot.until(State.SEARCH)
	pilot.boss._hurtbox.receive_hit(5, Vector2.ZERO)
	await pilot.until(State.LOCK)
	await pilot.place(5896)
	await pilot.until(State.DIZZY)
	ctx.check(not pilot.boss.crates[0].is_down(), "A crate is up when the team is lost")
	pilot.party.respawn_team()
	await ctx.physics_frames(120)
	ctx.check(pilot.boss.is_dormant() and pilot.lost() == 0, "It should be asleep again, at full health")
	ctx.check(pilot.boss.crates[0].is_down() and pilot.boss.crates[1].is_down(), "with both crates down")
	ctx.check(absf(pilot.who().global_position.x - 5380.0) < 40.0, "and the team at the repair post (%.0f)" % pilot.who().global_position.x)
	ctx.check(not pilot.level.get_node("BossArena/LeftGate").is_closed(), "with the way in open")


func test_beaten_it_kneels_and_shows_the_way_on(ctx: TestContext) -> void:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, 0, 5940, true)
	var boss: NightWatch = pilot.boss
	var cleared: Array[int] = [0]
	pilot.level.connect("cleared", func() -> void: cleared[0] += 1)
	(pilot.level.get_node("BossArena") as BossArena)._on_trigger_body_entered(pilot.who())
	await pilot.until(State.SEARCH)
	boss._hurtbox.receive_hit(24, Vector2.ZERO)
	while HitStop.is_active():
		await ctx.physics_frames(1)
	await ctx.physics_frames(80)
	var lamp: Searchlight = boss.get_node("Lamp")
	ctx.check(is_instance_valid(boss) and boss.state == State.BEATEN, "It should still be there")
	ctx.check(lamp.is_lit() and lamp.sees(Rect2(6200, 160, 32, 48)), "its lamp on the door")
	ctx.check((boss.get_node("Visual/Mark") as CanvasItem).self_modulate.b < 0.5, "and Dirge's mark out")
	pilot.hold(KEY_D, true)
	for i in 240:
		if cleared[0] > 0:
			break
		await ctx.physics_frames(1)
	pilot.let_go()
	ctx.check(cleared[0] == 1, "She should walk past it, out of the door")
	ctx.check(pilot.who().get_health().health == 4, "without being hurt")
