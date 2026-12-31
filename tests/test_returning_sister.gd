extends RefCounted
## A sister who comes back on stage is only where she appears, never for a
## moment where she left: whatever is at that old spot must not notice her.

const LEVEL: String = "res://scenes/levels/magic_cliffs.tscn"
const POST_AT: Vector2 = Vector2(2264, 124)


func _load(ctx: TestContext) -> Node:
	var level: Node = ctx.load_room(LEVEL)
	for node in level.get_children():
		if node is PatrolBot or node is TurretBot or node is SwoopBot:
			node.free()
	await ctx.physics_frames(30)
	return level


func _walk(ctx: TestContext, frames: int) -> void:
	ctx.press_key(KEY_D)
	await ctx.physics_frames(frames)
	ctx.release_key(KEY_D)
	await ctx.physics_frames(4)


func test_swapping_keeps_the_latest_checkpoint(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var party: Party = level.get_node("Party")
	var hills: Checkpoint = level.get_node("CheckpointHills")
	party.get_active().global_position = Vector2(740, 108)
	await ctx.physics_frames(15)
	await _walk(ctx, 8)
	ctx.check(hills.is_lit(), "Setup: she should stand at the first post")
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(16)
	party.get_active().global_position = POST_AT
	await ctx.physics_frames(30)
	ctx.check(party.respawn_point == POST_AT, "Setup: her sister should light the next post")
	await _walk(ctx, 20)
	await ctx.tap_key(KEY_Q)
	await ctx.physics_frames(16)
	ctx.check(party.respawn_point == POST_AT and not hills.is_lit(), "Swapping back should not light the old post again (respawn at %s)" % party.respawn_point)


## Knocked out one after the other in the boss room's doorway, as in a fight.
func test_a_wipe_in_the_doorway_does_not_restart_the_fight(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var party: Party = level.get_node("Party")
	var arena: BossArena = level.get_node("BossArena")
	var starts: Array[int] = [0]
	arena.fight_started.connect(func() -> void: starts[0] += 1)
	party.get_active().global_position = Vector2(3285, 1468)
	await ctx.physics_frames(20)
	ctx.press_key(KEY_D)
	for i in 200:
		await ctx.physics_frames(1)
		if arena.state == BossArena.State.FIGHTING:
			break
	ctx.release_key(KEY_D)
	await ctx.physics_frames(10)
	for i in 3:
		party.get_active().get_health().take_damage(99)
		await ctx.physics_frames(30)
	await ctx.physics_frames(60)
	ctx.check(not party.is_down(party.get_active()), "Setup: the team should be back")
	ctx.check(starts[0] == 1 and arena.state == BossArena.State.WAITING, "The fight should wait for her (%d starts)" % starts[0])
	ctx.check(not arena.get_node("LeftGate").is_closed(), "with the way in open")
	for i in 2:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(16)
		ctx.check(arena.state == BossArena.State.WAITING, "Swapping outside should not start it either")


func test_old_spikes_do_not_hurt_her_somewhere_else(ctx: TestContext) -> void:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	var pilot := AvalanchePilot.new(ctx, level)
	pilot.avalanche.speed = 0.0
	pilot.avalanche.longest_lead = 5000.0
	pilot.who().global_position = POST_AT
	await ctx.physics_frames(20)
	await pilot.walk_in()
	await ctx.physics_frames(90)
	(pilot.prop("FloorOne") as CrumblingFloor).crumble(0.0)
	pilot.avalanche._move_screen(456.0)
	var gigi: Sister = pilot.who()
	gigi.get_health().health = 1
	gigi.arrive_at(Vector2(2522, 600), 0.0)
	await ctx.physics_frames(60)
	ctx.check(pilot.party.is_down(gigi), "Setup: Gigi should be down on the spikes")
	gigi.get_health().restore()
	var falls: Array[int] = [0]
	pilot.avalanche.fell.connect(func(_to: Vector2) -> void: falls[0] += 1)
	var safe := Vector2(AvalanchePilot.column(20.0), 36 * 16.0 - 21.0)
	pilot.who().arrive_at(safe, 0.0)
	await ctx.physics_frames(30)
	falls[0] = 0
	await pilot.swap_to(AvalanchePilot.GIGI)
	await ctx.physics_frames(20)
	ctx.check(falls[0] == 0 and gigi.get_health().health == gigi.get_health().max_health, "She should be unhurt")
	ctx.check(gigi.global_position.distance_to(safe) < 8.0, "and stay where she swapped in (at %s)" % gigi.global_position)
