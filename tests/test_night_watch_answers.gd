extends RefCounted
## Each sister's answer to the Night Watch: with her real buttons, and that it
## is worth something only at the right moment.

const State := NightWatch.State
const GIGI: int = 0
const EVIE: int = 1
const LUCY: int = 2
const HUSH: int = 3


func test_gigi_dashes_through_its_legs(ctx: TestContext) -> void:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, GIGI, 5950, true)
	var boss: NightWatch = pilot.boss
	boss.start_fight()
	pilot.hold(KEY_D, true)
	await ctx.physics_frames(3)
	pilot.hold(KEY_D, false)
	await pilot.until(State.CHARGE)
	while boss.state == State.CHARGE and boss.global_position.x - pilot.who().global_position.x > 75.0:
		await ctx.physics_frames(1)
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(30)
	ctx.check(boss.is_dizzy() and boss._state_left > 1.5, "It should trip: a full opening")
	ctx.check(pilot.lost() == 3, "for triple damage (%d)" % pilot.lost())
	ctx.check(pilot.who().get_health().health == 4, "and she gets through unhurt")


func test_evie_slides_through_and_hits_the_batteries(ctx: TestContext) -> void:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, EVIE, 5896, true)
	var boss: NightWatch = pilot.boss
	boss.start_fight()
	await pilot.until(State.SEARCH)
	while boss.global_position.x - pilot.who().global_position.x > 62.0 and boss.state == State.SEARCH:
		await ctx.physics_frames(1)
	ctx.check(boss.state == State.SEARCH, "Behind the crate it should not see her")
	pilot.hold(KEY_D, true)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_L)
	pilot.hold(KEY_D, false)
	await ctx.physics_frames(2)
	for i in 300:
		if not HitStop.is_active() and not (pilot.who().get_node("Slide") as SlideAbility).is_sliding():
			break
		await ctx.physics_frames(1)
	ctx.check(pilot.who().global_position.x > boss.global_position.x + 10.0, "Her slide should take her between its legs")
	ctx.check(pilot.who().get_health().health == 4, "unhurt")
	ctx.check(pilot.lost() == 1, "The slide itself is an ordinary hit (%d)" % pilot.lost())
	pilot.hold(KEY_A, true)
	await ctx.physics_frames(2)
	pilot.hold(KEY_A, false)
	await ctx.physics_frames(10)
	await ctx.tap_key(KEY_J)
	for i in 60:
		if pilot.lost() > 1:
			break
		await ctx.physics_frames(1)
	ctx.check(pilot.lost() == 3, "A star in its back should count double (%d)" % pilot.lost())
	ctx.check(boss.facing == 1, "and it should turn round to look")


func test_lucy_smashes_its_hanging_head(ctx: TestContext) -> void:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, LUCY, 5896, true)
	var boss: NightWatch = pilot.boss
	boss.start_fight()
	await pilot.until(State.SEARCH)
	boss.global_position.x = 5950.0
	boss._get_dizzy(boss.crate_dizzy_time)
	await ctx.physics_frames(5)
	pilot.hold(KEY_D, true)
	await ctx.tap_key(KEY_SPACE, 21)
	await ctx.tap_key(KEY_SPACE, 12)
	pilot.hold(KEY_D, false)
	pilot.hold(KEY_J, true)
	for i in 60:
		if pilot.lost() > 0:
			break
		await ctx.physics_frames(1)
	pilot.let_go()
	ctx.check(pilot.lost() >= 3, "Her smash should count triple (%d)" % pilot.lost())


## A flare at the right wall, with Hush `away` px from it.
func _silence_from(ctx: TestContext, away: float) -> WatchPilot:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, HUSH, 6146.0 - away)
	pilot.boss.start_fight()
	pilot.boss.global_position.x = 6146.0
	pilot.boss._set_facing(1)
	pilot.boss._start_flare()
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(16)
	return pilot


func test_hush_silences_the_flare(ctx: TestContext) -> void:
	var pilot: WatchPilot = await _silence_from(ctx, 70.0)
	var boss: NightWatch = pilot.boss
	var flares: Array[int] = [0]
	boss.flared.connect(func() -> void: flares[0] += 1)
	ctx.check(boss.is_dizzy() and boss._state_left > 2.0, "No flare, and a full opening")
	ctx.check(boss.get_node("Flare").swelling == 0.0, "The light should be gone")
	boss._hurtbox.receive_hit(1, Vector2(6100, 180), &"sword")
	ctx.check(pilot.lost() == 2, "Her hits should count double")
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(30)
	boss._hurtbox.receive_hit(1, Vector2(6100, 180), &"sword")
	ctx.check(pilot.lost() == 3, "but only hers")
	await pilot.until(State.SEARCH)
	ctx.check(flares[0] == 0, "It should not flare after all")


func test_silence_has_to_be_close_and_never_stops_the_robot(ctx: TestContext) -> void:
	var pilot: WatchPilot = await _silence_from(ctx, 110.0)
	ctx.check(pilot.boss.state == State.FLARE, "From too far away it should go on")
	ctx.check(pilot.boss.find_children("*", "Stoppable", true, false).is_empty(), "A boss never stops")
	await pilot.until(State.SEARCH)
	await ctx.physics_frames(10)
	pilot.boss.hear_silence(pilot.boss.global_position, 64.0)
	var x: float = pilot.boss.global_position.x
	await ctx.physics_frames(10)
	ctx.check(pilot.boss.state == State.SEARCH and absf(pilot.boss.global_position.x - x) > 4.0, "While it searches, silence should do nothing")


func test_answers_are_worth_nothing_at_other_times(ctx: TestContext) -> void:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, GIGI, 5896)
	var boss: NightWatch = pilot.boss
	boss.start_fight()
	await pilot.until(State.SEARCH)
	# She stays where she is; it turns its front or its back to her.
	var side: int = 1 if pilot.who().global_position.x > boss.global_position.x else -1
	var right: Dictionary[StringName, Array] = {
		&"dash": [State.CHARGE], &"smash": [State.DIZZY], &"shuriken": [State.SEARCH], &"sword": [], &"air_slash": [], &"rising_slash": []}
	for state: State in [State.SEARCH, State.LOCK, State.CHARGE, State.TO_WALL, State.FLARE, State.DIZZY]:
		boss.state = state
		for attack in right:
			for behind: bool in [false, true]:
				boss.facing = -side if behind else side
				var worth: int = boss._weakness_multiplier(attack)
				var special: bool = state in right[attack] and (behind or attack != &"shuriken")
				ctx.check((worth > 1) == special, "%s in state %d, behind %s: %d" % [attack, state, behind, worth])
	boss.state = State.SEARCH


## Hit in the back it turns round, so nobody can follow it and go on hitting.
func test_a_hit_in_the_back_turns_it_round(ctx: TestContext) -> void:
	var pilot: WatchPilot = await WatchPilot.enter(ctx, GIGI, 6150)
	pilot.boss.start_fight()
	await pilot.until(State.SEARCH)
	pilot.boss._hurtbox.receive_hit(1, pilot.who().global_position, &"sword")
	ctx.check(pilot.boss.facing == 1 and pilot.lost() == 1, "It should look where that came from")
	ctx.check(await pilot.until(State.LOCK, 200), "and find her")
