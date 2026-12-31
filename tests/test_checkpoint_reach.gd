extends RefCounted
## No jump clears a checkpoint without lighting it, in any stage.

const STAGES: Array[String] = ["magic_cliffs", "sunset_harbor", "neon_city", "heart_tower"]
## How far before the post she takes off.
const TAKE_OFFS: Array[float] = [35.0, 50.0, 65.0]


func test_jumping_over_a_post_lights_it(ctx: TestContext) -> void:
	var level: Node = ctx.load_room("res://scenes/levels/magic_cliffs.tscn")
	for node in level.get_children():
		if node is PatrolBot or node is TurretBot or node is SwoopBot:
			node.free()
	await ctx.physics_frames(30)
	var party: Party = level.get_node("Party")
	var post: Checkpoint = level.get_node("CheckpointHills")
	var lit: Array[int] = [0]
	post.reached.connect(func(_post: Checkpoint, _sister: Sister) -> void: lit[0] += 1)
	for index: int in [0, 2]:
		while party.members[index] != party.get_active():
			await ctx.tap_key(KEY_E)
			await ctx.physics_frames(16)
		for distance in TAKE_OFFS:
			var sister: Sister = party.get_active()
			sister.arrive_at(post.global_position + Vector2(-distance - 40.0, -21), 0.0)
			await ctx.physics_frames(10)
			lit[0] = 0
			ctx.press_key(KEY_D)
			while sister.global_position.x < post.global_position.x - distance:
				await ctx.physics_frames(1)
			ctx.press_key(KEY_SPACE)
			var highest: float = 0.0
			for i in 60:
				if i == 20 and index == 2:
					# Lucy goes higher still.
					ctx.release_key(KEY_SPACE)
					await ctx.physics_frames(1)
					ctx.press_key(KEY_SPACE)
				await ctx.physics_frames(1)
				if absf(sister.global_position.x - post.global_position.x) < 4.0:
					highest = post.global_position.y - sister.global_position.y - 20.0
				if sister.global_position.x > post.global_position.x + 20.0:
					break
			ctx.release_key(KEY_SPACE)
			ctx.release_key(KEY_D)
			ctx.check(lit[0] >= 1, "%s, %d px up over the post after jumping %d px before it, should light it" % [sister.name, highest, distance])


## The reach may not poke through a floor into the room above.
func test_no_post_reaches_a_floor_above(ctx: TestContext) -> void:
	for stage in STAGES:
		var level: Node2D = ctx.load_room("res://scenes/levels/%s.tscn" % stage)
		await ctx.physics_frames(5)
		var posts: Array[Node] = level.get_tree().get_nodes_in_group(Checkpoint.GROUP)
		ctx.check(posts.size() >= 4, "Setup: %s should have its posts" % stage)
		for node in posts:
			var post := node as Checkpoint
			var shape: CollisionShape2D = post.get_node("CollisionShape2D")
			var tall: float = (shape.shape as RectangleShape2D).size.y
			ctx.check(tall >= 150.0 and is_equal_approx(shape.position.y, -tall / 2.0), "%s should reach from the ground past a double jump" % post.name)
			# From the top down: only open air or the rock right above the post.
			var top: Vector2 = post.global_position - Vector2(0, tall)
			var query := PhysicsPointQueryParameters2D.new()
			query.collision_mask = 1
			var was_rock: bool = false
			var floors: int = 0
			for y in range(0, int(tall) - 4, 8):
				query.position = top + Vector2(0, y)
				var is_rock: bool = not level.get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()
				if is_rock and not was_rock and y >= 40:
					floors += 1
				was_rock = is_rock
			ctx.check(floors == 0, "%s in %s should not reach a floor above it" % [post.name, stage])
		await ctx.reset()
