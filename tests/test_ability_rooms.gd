extends RefCounted
## The final stage's obstacles: each opens for its sister's move, for nothing
## else, and stays open. Then the repair posts between the rooms.

const ATTACKS: Array[StringName] = [&"sword", &"air_slash", &"dash", &"rising_slash", &"shuriken", &"slide", &"smash"]


func test_each_obstacle_opens_for_one_move_only(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(1960, 208))
	var needs: Dictionary = {"BarrierLow": &"dash", "Hatch": &"rising_slash", "BarrierHigh": &"dash", "Switch": &"shuriken", "CrackedFloor": &"smash"}
	for name: String in needs:
		var lock: AbilityLock = level.get_node(name + "/Lock")
		for attack in ATTACKS.filter(func(a: StringName) -> bool: return a != needs[name]):
			lock.receive_hit(9, lock.global_position, attack)
			lock._invulnerable_left = 0.0
			ctx.check(not lock.is_open(), "%s should not open for %s" % [name, attack])
		lock.receive_hit(1, lock.global_position, needs[name])
		ctx.check(lock.is_open(), "%s should open for %s" % [name, needs[name]])


func test_the_marks_have_three_shapes(ctx: TestContext) -> void:
	var shapes: Array = SisterMark.SHAPES.values()
	ctx.check(shapes[0] != shapes[1] and shapes[1] != shapes[2] and shapes[0] != shapes[2], "Color should not be the only sign")
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(1960, 208))
	var owners: Dictionary = {"BarrierLow": 0, "Hatch": 0, "BarrierHigh": 0, "DuctHigh": 1, "Switch": 1, "DuctLow": 1, "CrackedFloor": 2}
	for name: String in owners:
		var mark: SisterMark = level.get_node(name + "/Mark")
		ctx.check(mark.who == owners[name] and mark.is_visible_in_tree(), "%s should carry its sister's symbol" % name)
	ctx.check((level.get_node("GapMark") as SisterMark).who == SisterMark.Who.LUCY, "and the gap Lucy's")


func test_a_repair_post_brings_everyone_back(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(2040, 208))
	var party: Party = level.get_node("Party")
	var post: RepairPost = level.get_node("RepairPostGigi")
	var count: Array[int] = [0]
	post.repaired.connect(func() -> void: count[0] += 1)
	for round in 2:
		party.members[1].get_health().take_damage(99)
		party.members[2].get_health().take_damage(2)
		party.get_active().global_position = post.position - Vector2(0, 21)
		await ctx.physics_frames(15)
		for sister in party.members:
			ctx.check(sister.get_health().health == sister.get_health().max_health, "%s should be whole again" % sister.name)
		ctx.check(count[0] == round + 1, "It should work every time")
		await TowerRooms.place(ctx, level, 0, Vector2(2000, 208))
	await TowerRooms.place(ctx, level, 0, post.position)
	ctx.check(count[0] == 2, "but stay quiet when no one is hurt")
	ctx.check(post.is_lit() and party.respawn_point.x == post.position.x, "and it is a checkpoint too")


func test_the_team_gets_up_even_if_lucy_falls_for_good(ctx: TestContext) -> void:
	var level: Node = await TowerRooms.enter(ctx, 2, Vector2(2856, 208))
	var lucy: Sister = TowerRooms.who(level)
	lucy.get_health().take_damage(lucy.get_health().max_health - 1)
	lucy.global_position = Vector2(3140, 230)
	await ctx.physics_frames(150)
	var party: Party = level.get_node("Party")
	ctx.check(not party.is_down(lucy), "The way back to the post should bring her back")
	ctx.check(absf(party.get_active().global_position.x - 2856.0) < 12.0 and party.get_active().is_on_floor(), "and the team should stand at it (at %s)" % party.get_active().global_position)


func test_posts_stand_on_the_floor_in_every_room(ctx: TestContext) -> void:
	var level: Node2D = await TowerRooms.enter(ctx, 0, Vector2(1960, 208))
	var posts: Array[Node] = level.get_children().filter(func(node: Node) -> bool: return node is Checkpoint)
	ctx.check(posts.size() == 6 and posts.all(func(node: Node) -> bool: return node is RepairPost), "The lobby, each room, the way up and the top should have one")
	for post: RepairPost in posts:
		var query := PhysicsRayQueryParameters2D.create(post.position + Vector2(0, -20), post.position + Vector2(0, 2), 1)
		var found: Dictionary = level.get_world_2d().direct_space_state.intersect_ray(query)
		ctx.check(not found.is_empty() and absf(found.position.y - post.position.y) < 1.0, "%s should stand on the floor" % post.name)


func test_no_bot_ever_reaches_a_repair_post(ctx: TestContext) -> void:
	ctx.tree.paused = false
	var level: Node = ctx.load_room(TowerRooms.LEVEL)
	await ctx.physics_frames(5)
	# With every obstacle out of the way.
	for name in ["BarrierLow", "Hatch", "BarrierHigh", "Switch", "CrackedFloor"]:
		var lock: AbilityLock = level.get_node(name + "/Lock")
		lock.receive_hit(1, Vector2.ZERO, lock.opens_for)
	var bots: Array[Node] = level.get_children().filter(func(node: Node) -> bool: return node is PatrolBot)
	var posts: Array[Node] = level.get_children().filter(func(node: Node) -> bool: return node is RepairPost)
	var nearest: float = INF
	for i in 1200:
		await ctx.physics_frames(1)
		for bot: Node2D in bots:
			for post: Node2D in posts:
				nearest = minf(nearest, bot.global_position.distance_to(post.global_position))
	ctx.check(nearest > 40.0, "The posts should be safe places (a bot came within %.0f px)" % nearest)
