extends RefCounted
## Reaching the top floor is enough to keep the climb: no need to touch the
## post up there first.

## The top floor just past the opening she comes up through, short of the post.
const LANDING: Vector2 = Vector2(3900, -992)


## Starts the climb, then puts her on the top floor as its clock runs out.
func _reach_the_top(ctx: TestContext) -> Node:
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(3640, 208))
	var dark: RisingDark = level.get_node("RisingDark")
	await ClimbPilot.new(ctx, level).walk_to(3800)
	await ctx.physics_frames(60)
	ctx.check(dark.is_climbing(), "Setup: the climb should be on")
	dark._elapsed = dark.start_delay + dark.climb_height / dark.speed - 1.0
	TowerRooms.who(level).arrive_at(LANDING - Vector2(0, 21), 0.0)
	for i in 30:
		await ctx.physics_frames(1)
		if dark.has_escaped():
			break
	ctx.check(dark.has_escaped(), "Setup: she should be up (at %s)" % TowerRooms.who(level).global_position)
	await ctx.physics_frames(2)
	return level


func test_the_top_floor_lights_the_post(ctx: TestContext) -> void:
	var level: Node = await _reach_the_top(ctx)
	var party: Party = level.get_node("Party")
	var top: Checkpoint = level.get_node("RepairPostTop")
	ctx.check(top.is_lit() and party.respawn_point == top.get_respawn_position(), "Being up should count at once (respawn at %s)" % party.respawn_point)
	ctx.check(not (level.get_node("RepairPostClimb") as Checkpoint).is_lit(), "and the post below should go dark")


## At once, with the screen still catching up, and once it has settled.
func test_falling_back_in_does_not_cost_the_climb(ctx: TestContext) -> void:
	for wait: int in [0, 120]:
		var level: Node = await _reach_the_top(ctx)
		var dark: RisingDark = level.get_node("RisingDark")
		var top: Checkpoint = level.get_node("RepairPostTop")
		await ctx.physics_frames(wait)
		var deepest: float = -INF
		ctx.press_key(KEY_A)
		for i in 240:
			await ctx.physics_frames(1)
			var y: float = TowerRooms.who(level).global_position.y
			if deepest > -900.0 and y < -1000.0:
				break
			deepest = maxf(deepest, y)
		ctx.release_key(KEY_A)
		await ctx.physics_frames(10)
		var sister: Sister = TowerRooms.who(level)
		ctx.check(deepest > -900.0, "Setup: she should fall in (down to %d)" % deepest)
		ctx.check(sister.global_position.distance_to(top.get_respawn_position()) < 40.0, "She should be back at the top post (at %s)" % sister.global_position)
		ctx.check(dark.has_escaped(), "and the climb should stay done")
		await ctx.reset()


func test_a_lost_team_comes_back_at_the_top(ctx: TestContext) -> void:
	var level: Node = await _reach_the_top(ctx)
	for sister in (level.get_node("Party") as Party).members:
		sister.get_health().take_damage(99)
	await ctx.physics_frames(60)
	var top: Checkpoint = level.get_node("RepairPostTop")
	ctx.check(TowerRooms.who(level).global_position.distance_to(top.get_respawn_position()) < 40.0, "The team should come back up there (at %s)" % TowerRooms.who(level).global_position)
	ctx.check((level.get_node("RisingDark") as RisingDark).has_escaped(), "with the climb still done")
