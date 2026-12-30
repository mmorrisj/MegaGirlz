extends RefCounted
## The cave in Magic Cliffs: shield bots, the cannon arm, and cracked rock
## that only the cannon opens. Everything on the way through can be done
## without it. The avalanche between the hall and the way out has tests of
## its own (test_avalanche.gd).

const LEVEL: String = "res://scenes/levels/magic_cliffs.tscn"
const CANNON: GadgetKind = preload("res://assets/gadgets/cannon_arm.tres")
## From the mouth to the shaft, and from its bottom to the boss's island.
const FROM: int = 1108
const TO: int = 2340
const OUT_FROM: int = 2836
const OUT_TO: int = 3228


func _floor_y(level: Node2D, x: float, from_y: float) -> float:
	# From inside the cave, under its ceiling.
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, from_y), Vector2(x, from_y + 160), 1)
	var hit: Dictionary = level.get_world_2d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN


## The sister in place `index` on stage at `at`.
func _enter(ctx: TestContext, index: int, at: Vector2) -> Array:
	var level: Node2D = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	for i in index:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(16)  # past the swap cooldown
	var sister: Sister = (level.get_node("Party") as Party).get_active()
	sister.global_position = at
	await ctx.physics_frames(20)
	return [level, sister]


func _clear_robots(level: Node) -> void:
	for node in level.get_children():
		if node is ShieldBot or node is SwoopBot or node is TurretBot or node is PatrolBot:
			node.free()


func test_no_pits_and_room_to_stand(ctx: TestContext) -> void:
	var level: Node2D = ctx.load_room(LEVEL)
	_clear_robots(level)
	await ctx.physics_frames(3)
	var space: PhysicsDirectSpaceState2D = level.get_world_2d().direct_space_state
	for x: int in range(FROM, TO, 4) + range(OUT_FROM, OUT_TO, 4):
		var floor_y: float = _floor_y(level, x, 100.0 if x < TO else 1476.0)
		if is_nan(floor_y):
			ctx.check(false, "There should be floor at x %d" % x)
			continue
		var up := PhysicsRayQueryParameters2D.create(Vector2(x, floor_y - 1), Vector2(x, floor_y - 60), 1)
		ctx.check(space.intersect_ray(up).is_empty(), "There should be room to stand and hop at x %d" % x)


## Holds right the whole way and jumps over robots and steps, as a player in
## a hurry would. Hurt like anyone, and never using the cannon.
func test_each_sister_can_cross_without_the_cannon(ctx: TestContext) -> void:
	for index in 3:
		var setup: Array = await _enter(ctx, index, Vector2(1086, 90))
		var level: Node2D = setup[0]
		var sister: Sister = setup[1]
		ctx.press_key(KEY_D)
		var frames: int = 0
		while sister.global_position.x < TO and sister.visible and frames < 1500:
			await ctx.physics_frames(1)
			frames += 1
			if sister.is_on_floor() and (sister.is_on_wall() or _robot_ahead(level, sister)):
				ctx.press_key(KEY_SPACE)
				await ctx.physics_frames(20)
				ctx.release_key(KEY_SPACE)
		ctx.release_key(KEY_D)
		ctx.check(sister.global_position.x >= TO, "%s should get through (got to x %.0f, health %d)" % [sister.name, sister.global_position.x, sister.get_health().health])
		await ctx.reset()


func _robot_ahead(level: Node, sister: Sister) -> bool:
	for node in level.get_children():
		if node is ShieldBot or node is TurretBot:
			var ahead: float = node.global_position.x - sister.global_position.x
			if ahead > 0.0 and ahead < 48.0:
				return true
	return false


func test_robots_stay_in_their_places(ctx: TestContext) -> void:
	var level: Node2D = ctx.load_room(LEVEL)
	var ranges: Dictionary = {"ShieldBotMouth": [1216, 1472], "ShieldBotHall": [1504, 1808], "ShieldBotGuard": [1840, 2016]}
	for bot_name: String in ranges:
		(level.get_node(bot_name) as ShieldBot).walk_speed = 160.0  # a long wait in a short time
	for i in 40:
		await ctx.physics_frames(10)
		for bot_name: String in ranges:
			var bot: ShieldBot = level.get_node(bot_name)
			ctx.check(bot.global_position.x > ranges[bot_name][0] and bot.global_position.x < ranges[bot_name][1] and bot.global_position.y > 165.0,
				"%s should stay in its room (at %s)" % [bot_name, bot.global_position])


## From where she takes the cannon, over the step, at the robot in the hall.
func test_a_shot_from_the_pickup_hits_the_next_robot(ctx: TestContext) -> void:
	var setup: Array = await _enter(ctx, 0, Vector2(1086, 90))
	var gigi: Sister = setup[1]
	setup[0].get_node("ShieldBotMouth").free()
	var bot: ShieldBot = setup[0].get_node("ShieldBotHall")
	bot.set_physics_process(false)
	bot.global_position.x = 1600.0
	gigi.global_position = Vector2(1448, 150)
	await ctx.physics_frames(10)
	await ctx.tap_key(KEY_I)
	await ctx.physics_frames(60)
	ctx.check(not bot.has_shield(), "The first shot should break the next robot's shield")


func test_the_cannon_opens_the_rock_to_the_heart(ctx: TestContext) -> void:
	var setup: Array = await _enter(ctx, 0, Vector2(2967, 1526))
	var level: Node2D = setup[0]
	var gigi: Sister = setup[1]
	var rock: CrackedRock = level.get_node("CrackedRock")
	_clear_robots(level)
	gigi.get_health().take_damage(1)
	await ctx.tap_key(KEY_D, 3)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(40)
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(40)
	ctx.check(rock.is_solid() and gigi.global_position.x < 3008.0, "Her sword and her dash should not break it")
	gigi.get_gadget_slot().take(CANNON)
	await ctx.tap_key(KEY_I)
	await ctx.physics_frames(40)
	ctx.check(not rock.is_solid() and not rock.visible, "The cannon should")
	await ctx.tap_key(KEY_D, 60)
	ctx.check(gigi.get_health().health == gigi.get_health().max_health, "The heart behind it should heal her")


func test_stars_and_smashes_bounce_off_the_rock(ctx: TestContext) -> void:
	for index: int in [1, 2]:
		var setup: Array = await _enter(ctx, index, Vector2(2992, 1526))
		var rock: CrackedRock = setup[0].get_node("CrackedRock")
		_clear_robots(setup[0])
		var refused: Array[int] = [0]
		rock.resisted.connect(func() -> void: refused[0] += 1)
		await ctx.tap_key(KEY_D, 3)
		if index == 2:
			await ctx.tap_key(KEY_SPACE, 8)
			await ctx.tap_key(KEY_SPACE, 8)
		await ctx.tap_key(KEY_J)
		await ctx.physics_frames(50)
		ctx.check(rock.is_solid() and refused[0] > 0, "%s's attack should bounce off (%d did)" % [setup[1].name, refused[0]])
		await ctx.reset()


func test_a_lost_team_starts_at_the_mouth_with_the_cannon_back(ctx: TestContext) -> void:
	var setup: Array = await _enter(ctx, 0, Vector2(1086, 90))
	var level: Node2D = setup[0]
	var gigi: Sister = setup[1]
	var party: Party = level.get_node("Party")
	ctx.check((level.get_node("CheckpointCave") as Checkpoint).is_lit(), "The mouth should have a checkpoint")
	gigi.global_position = Vector2(1448, 150)
	await ctx.physics_frames(5)
	var pickup: GadgetPickup = level.get_node("CannonPickup")
	ctx.check(pickup.is_taken() and gigi.get_gadget_slot().get_gadget() != null, "She should take the cannon behind the first shield bot")
	for sister in party.members:
		sister.get_health().take_damage(99)
	await ctx.physics_frames(60)
	ctx.check(party.get_active().global_position.distance_to(level.get_node("CheckpointCave").get_respawn_position()) < 4.0, "The team should come back at the mouth")
	ctx.check(not pickup.is_taken(), "and the cannon with them")
