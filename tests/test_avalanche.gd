extends RefCounted
## The avalanche in the Magic Cliffs cave: a timed race down a shaft, played
## with real button presses.

const LEVEL: String = "res://scenes/levels/magic_cliffs.tscn"
## In front of the shaft, next to its checkpoint.
const START: Vector2 = Vector2(2264, 124)
const BOTTOM_Y: float = 1200.0


## The sister in place `index`, about to walk into the shaft.
func _enter(ctx: TestContext, index: int) -> Array:
	var level: Node2D = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	for i in index:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(16)  # past the swap cooldown
	var party: Party = level.get_node("Party")
	party.get_active().global_position = START
	await ctx.physics_frames(20)
	return [level, party, level.get_node("Avalanche") as Avalanche]


func _walk_in(ctx: TestContext, avalanche: Avalanche) -> void:
	ctx.press_key(KEY_D)
	for i in 200:
		await ctx.physics_frames(1)
		if avalanche.is_running():
			break
	ctx.release_key(KEY_D)


## Runs to each gap and drops, hopping over bumps, until she is out or
## `frames` have passed. Returns the frames taken from when the floor broke,
## or -1. Calls `each_frame` on the way.
func _go_down(ctx: TestContext, party: Party, avalanche: Avalanche, each_frame: Callable = Callable(), frames: int = 3600) -> int:
	var key: int = KEY_D
	var ledge_y: float = START.y
	var taken: int = 0
	var at_wall: int = 0
	ctx.press_key(key)
	for i in frames:
		await ctx.physics_frames(1)
		var sister: Sister = party.get_active()
		if avalanche.has_escaped():
			ctx.release_key(key)
			return taken
		if not avalanche.is_running():
			break
		if avalanche.floor_piece.is_broken():
			taken += 1
		if each_frame:
			each_frame.call(sister)
		# More than a frame: a sister swapped in still has her last contact.
		at_wall = at_wall + 1 if sister.is_on_wall() else 0
		if not sister.is_on_floor():
			continue
		if sister.global_position.y > ledge_y + 60.0:
			# The first ledge has its gap on the right, then they alternate.
			ctx.release_key(key)
			if ledge_y > START.y + 30.0:
				key = KEY_A if key == KEY_D else KEY_D
			ledge_y = sister.global_position.y
			ctx.press_key(key)
		elif at_wall > 1:
			ctx.press_key(KEY_SPACE)
			await ctx.physics_frames(8)
			ctx.release_key(KEY_SPACE)
	ctx.release_key(key)
	return -1


func _check_descent(ctx: TestContext, index: int) -> void:
	var setup: Array = await _enter(ctx, index)
	var party: Party = setup[1]
	var avalanche: Avalanche = setup[2]
	var sister: Sister = party.get_active()
	ctx.check((setup[0].get_node("CheckpointShaft") as Checkpoint).is_lit(), "There should be a checkpoint in front of the shaft")
	ctx.check(not avalanche.is_running(), "Nothing should start before she walks in")
	await _walk_in(ctx, avalanche)
	ctx.check(avalanche.is_running() and avalanche.entry_door.is_closed(), "Walking in should start it and shut the way back")
	var nearest: Array[float] = [INF]
	var farthest: Array[float] = [0.0]
	var taken: int = await _go_down(ctx, party, avalanche, func(who: Sister) -> void:
		var lead: float = who.global_position.y - avalanche.get_rock_y()
		if who.global_position.y > START.y + 60.0:  # past the broken floor
			nearest[0] = minf(nearest[0], lead)
			farthest[0] = maxf(farthest[0], lead))
	print("%s: %.1f s down, the rock %.0f to %.0f px behind" % [sister.name, taken / 60.0, nearest[0], farthest[0]])
	ctx.check(taken > 0, "%s should get out (at %s)" % [sister.name, sister.global_position])
	ctx.check(sister.get_health().health == sister.get_health().max_health, "%s should not be hurt" % sister.name)
	ctx.check(nearest[0] > 35.0, "A clean run should leave room to spare (%.0f px)" % nearest[0])
	# Read a frame after the rock moved, and she falls up to 7 px in one.
	ctx.check(farthest[0] <= avalanche.longest_lead + 8.0, "The rock should never be more than about half a screen behind (%.0f px)" % farthest[0])
	ctx.check(avalanche.exit_door.is_closed(), "The rock should shut the shaft behind her")
	await ctx.physics_frames(30)
	ctx.check((setup[0].get_node("RoomCamera") as RoomCamera).current_room.name == &"CaveExit", "She should be in the way out")
	ctx.press_key(KEY_A)
	await ctx.physics_frames(60)
	ctx.release_key(KEY_A)
	ctx.check(avalanche.has_escaped() and sister.global_position.x > 2832.0, "There should be no way back in")


func test_gigi_gets_down_alone_with_time_to_spare(ctx: TestContext) -> void:
	await _check_descent(ctx, 0)


func test_evie_gets_down_alone_with_time_to_spare(ctx: TestContext) -> void:
	await _check_descent(ctx, 1)


func test_lucy_gets_down_alone_with_time_to_spare(ctx: TestContext) -> void:
	await _check_descent(ctx, 2)


func test_standing_still_costs_a_health_and_starts_it_over(ctx: TestContext) -> void:
	var setup: Array = await _enter(ctx, 0)
	var party: Party = setup[1]
	var avalanche: Avalanche = setup[2]
	var gigi: Sister = party.get_active()
	await _walk_in(ctx, avalanche)
	var health: int = gigi.get_health().health
	for i in 1200:
		await ctx.physics_frames(1)
		if gigi.global_position.distance_to(START) < 30.0:
			break
	ctx.check(gigi.get_health().health == health - 1, "Being caught should cost 1 health (%d of %d left)" % [gigi.get_health().health, health])
	ctx.check(gigi.global_position.distance_to(START) < 30.0, "She should be back in front of the shaft (at %s)" % gigi.global_position)
	await ctx.physics_frames(10)
	ctx.check(not avalanche.is_running() and not avalanche.floor_piece.is_broken() and not avalanche.entry_door.is_closed(), "Everything should be back in place")
	ctx.check(avalanche.room.camera_top == -30 and not avalanche.run_sign.visible, "with the screen back at the top")
	await _walk_in(ctx, avalanche)
	await ctx.physics_frames(100)
	ctx.check(avalanche.is_running() and avalanche.floor_piece.is_broken(), "and it should start the same way again")


func test_a_lost_team_starts_in_front_of_the_shaft(ctx: TestContext) -> void:
	var setup: Array = await _enter(ctx, 0)
	var party: Party = setup[1]
	var avalanche: Avalanche = setup[2]
	await _walk_in(ctx, avalanche)
	await ctx.physics_frames(150)
	for sister in party.members:
		sister.get_health().take_damage(99)
	await ctx.physics_frames(60)
	var active: Sister = party.get_active()
	ctx.check(active.global_position.distance_to(START) < 30.0 and active.get_health().health == active.get_health().max_health, "The team should come back whole (at %s)" % active.global_position)
	ctx.check(not avalanche.is_running() and not avalanche.floor_piece.is_broken(), "and the shaft should be ready again")


## Where she stands, the ledge below must be on screen before she drops.
func test_the_next_ledge_is_always_in_sight(ctx: TestContext) -> void:
	var setup: Array = await _enter(ctx, 0)
	var avalanche: Avalanche = setup[2]
	var level: Node2D = setup[0]
	await _walk_in(ctx, avalanche)
	var seen: Array[int] = [0]
	var last: Array[float] = [INF]
	await _go_down(ctx, setup[1], avalanche, func(who: Sister) -> void:
		# The frame she leaves a ledge.
		if who.is_on_floor():
			last[0] = who.global_position.y
			return
		if is_inf(last[0]) or not avalanche.floor_piece.is_broken() or who.velocity.y < 0.0 or absf(who.global_position.y - last[0]) > 6.0:
			return
		var at: Vector2 = who.global_position
		last[0] = INF
		var query := PhysicsRayQueryParameters2D.create(at + Vector2(0, 26), at + Vector2(0, 400), 1)
		var hit: Dictionary = level.get_world_2d().direct_space_state.intersect_ray(query)
		if hit and hit.position.y < BOTTOM_Y + 4.0:
			seen[0] += 1
			ctx.check(hit.position.y + 8.0 < avalanche.room.camera_bottom, "The ground at y %.0f should be on screen (bottom %d)" % [hit.position.y, avalanche.room.camera_bottom]))
	ctx.check(seen[0] >= 10, "She should have left every ledge (%d)" % seen[0])


func test_swapping_and_pausing_on_the_way_down(ctx: TestContext) -> void:
	var setup: Array = await _enter(ctx, 0)
	var party: Party = setup[1]
	var avalanche: Avalanche = setup[2]
	await _walk_in(ctx, avalanche)
	await ctx.physics_frames(110)
	ctx.tree.paused = true
	var rock_y: float = avalanche.get_rock_y()
	await ctx.physics_frames(60)
	ctx.check(avalanche.get_rock_y() == rock_y, "The rock should wait while the game is paused")
	ctx.tree.paused = false
	var frame: Array[int] = [0]
	var taken: int = await _go_down(ctx, party, avalanche, func(_who: Sister) -> void:
		frame[0] += 1
		if frame[0] % 40 == 0:
			ctx.press_key(KEY_E)
		elif frame[0] % 40 == 3:
			ctx.release_key(KEY_E))
	ctx.release_key(KEY_E)
	ctx.check(taken > 0, "Swapping all the way down should work (at %s)" % party.get_active().global_position)
