extends RefCounted
## Hush as the fourth sister, and her silence: what it stops, for how long,
## and that everything carries on afterwards.

const ROOM: String = "res://scenes/levels/hush_room.tscn"
const BOTS: Array[String] = ["patrol_bot", "turret_bot", "swoop_bot", "shield_bot"]


## The room with Hush on stage, her sisters off, and nothing else moving.
func _room(ctx: TestContext) -> Node:
	var room: Node = ctx.load_room(ROOM)
	for other in ["PatrolBot", "TurretBot", "SlidingLedge"]:
		room.get_node(other).free()
	await ctx.physics_frames(20)
	return room


func _spawn(room: Node, path: String, at: Vector2) -> Node2D:
	var node: Node2D = load(path).instantiate()
	if node is SwoopBot or node is PatrolBot or node is TurretBot or node is ShieldBot:
		node.set(&"drop_chance", 0.0)
	node.position = at
	room.add_child(node)
	return node


func _stoppable(node: Node) -> Stoppable:
	return node.get_node("Stoppable")


func test_hush_is_the_fourth_sister(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var party: Party = room.get_node("Party")
	var hush: Sister = room.get_node("Hush")
	ctx.check(party.get_active() == hush, "Her practice room should start with Hush")
	ctx.check(hush.get_health().max_health == room.get_node("Gigi").get_health().max_health, "She should have as much health as the others")
	var others: Array[Sister] = [room.get_node("Gigi"), room.get_node("Evie"), room.get_node("Lucy")]
	for other in others:
		ctx.check(other.signature_color != hush.signature_color, "%s should have another color" % other.name)
	await ctx.tap_key(KEY_X)
	ctx.check(hush.is_attacking() and hush.attack_kind == Sister.AttackKind.GROUND, "She should slash with her sword")
	await ctx.physics_frames(40)
	await ctx.tap_key(KEY_E)
	ctx.check(party.get_active() == room.get_node("Gigi"), "Swapping on should bring Gigi")
	await ctx.physics_frames(16)
	await ctx.tap_key(KEY_Q)
	ctx.check(party.get_active() == hush, "Swapping back should bring Hush")


func test_every_overlay_follows_her_poses(ctx: TestContext) -> void:
	var body: SpriteFrames = load("res://assets/characters/hush/hush_frames.tres")
	var base: SpriteFrames = load("res://assets/characters/sister_base/sister_frames.tres")
	for animation in base.get_animation_names():
		ctx.check(body.has_animation(animation), "She should have the %s animation" % animation)
	for path in ["sister_base/robot_glow", "sister_base/slash_glow", "gadgets/cannon_arm/steel", "gadgets/cannon_arm/glow"]:
		var frames: SpriteFrames = load("res://assets/characters/%s_frames.tres" % path)
		for animation in body.get_animation_names():
			ctx.check(frames.has_animation(animation) and frames.get_frame_count(animation) == body.get_frame_count(animation),
				"%s should match her %s" % [path, animation])
	await ctx.physics_frames(1)


func test_silence_stops_every_small_robot_and_lets_it_go(ctx: TestContext) -> void:
	for bot_name in BOTS:
		var room: Node = await _room(ctx)
		var hush: Sister = room.get_node("Hush")
		var bot: Node2D = _spawn(room, "res://scenes/enemies/%s.tscn" % bot_name, hush.position + Vector2(48, 14))
		await ctx.physics_frames(2)
		await ctx.tap_key(KEY_L)
		await ctx.physics_frames(14)
		ctx.check(_stoppable(bot).is_stopped(), "%s should stop" % bot_name)
		var at: Vector2 = bot.position
		await ctx.physics_frames(90)
		ctx.check(bot.position == at, "%s should not move while stopped" % bot_name)
		ctx.check(hush.get_health().health == hush.get_health().max_health, "%s should not hurt her while stopped" % bot_name)
		await ctx.physics_frames(25)
		ctx.check(not _stoppable(bot).is_stopped() and bot.can_process() and bot.modulate == Color.WHITE, "%s should carry on after 2 seconds" % bot_name)
		ctx.check(_stoppable(bot).get_child_count() == 0, "The step on %s should be gone" % bot_name)


func test_silence_has_a_reach(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var hush: Sister = room.get_node("Hush")
	var bot: Node2D = _spawn(room, "res://scenes/enemies/turret_bot.tscn", hush.position + Vector2(110, 14))
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(30)
	ctx.check(not _stoppable(bot).is_stopped(), "A robot 110 px away should not stop")


func test_she_can_stand_on_a_stopped_robot(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var hush: Sister = room.get_node("Hush")
	var bot: Node2D = _spawn(room, "res://scenes/enemies/patrol_bot.tscn", hush.position + Vector2(0, 14))
	bot.get_node("ContactHitbox").set_deferred(&"monitoring", false)
	hush.position.y -= 50.0
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(50)
	var top: float = bot.position.y - 14.0  # its drawn head
	ctx.check(hush.is_on_floor() and absf(hush.position.y + 20.0 - top) < 1.0,
		"She should stand on its head (feet %.1f, top %.1f)" % [hush.position.y + 20.0, top])
	await ctx.physics_frames(90)
	ctx.check(hush.position.y + 20.0 > top + 5.0, "It should give way once it starts again")


func test_a_stopped_robot_can_be_hit_more_than_once(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var hush: Sister = room.get_node("Hush")
	var bot: PatrolBot = _spawn(room, "res://scenes/enemies/patrol_bot.tscn", hush.position + Vector2(30, 14))
	bot.get_health().max_health = 10
	bot.get_health().restore()
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(24)
	for i in 2:
		await ctx.tap_key(KEY_X)
		await ctx.physics_frames(30)
	ctx.check(_stoppable(bot).is_stopped(), "It should still be stopped")
	ctx.check(bot.get_health().health == 8, "Two slashes should both count (health %d)" % bot.get_health().health)


func test_a_stopped_shot_hangs_and_does_not_hurt(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var hush: Sister = room.get_node("Hush")
	var pellet: Projectile = load("res://scenes/projectiles/energy_pellet.tscn").instantiate()
	pellet.direction = Vector2.LEFT
	pellet.position = hush.position + Vector2(70, 0)
	room.add_child(pellet)
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(12)
	var at: Vector2 = pellet.position
	ctx.check(_stoppable(pellet).is_stopped() and at.x > hush.position.x + 12.0, "The shot should stop before it reaches her")
	await ctx.physics_frames(12)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(30)
	ctx.release_key(KEY_D)
	ctx.check(pellet.position == at and hush.position.x > at.x + 10.0, "It should hang there while she walks through it")
	ctx.check(hush.get_health().health == hush.get_health().max_health, "It should not hurt her")
	await ctx.physics_frames(80)
	ctx.check(not is_instance_valid(pellet) or pellet.position.x < at.x, "It should fly on afterwards")


func test_a_stopped_ledge_holds_her(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var hush: Sister = room.get_node("Hush")
	var ledge: SlidingLedge = load("res://scenes/props/sliding_ledge.tscn").instantiate()
	ledge.position = Vector2(hush.position.x, 180)
	ledge.travel = Vector2(60, -40)
	ledge.period = 3.0
	hush.position.y = 158.0
	room.add_child(ledge)
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(16)
	var at: Vector2 = ledge.position
	var stood: Vector2 = hush.position
	await ctx.physics_frames(80)
	ctx.check(ledge.position == at, "The ledge should stay put")
	ctx.check(hush.is_on_floor() and hush.position.distance_to(stood) < 1.0, "She should stand still on it (%s, %s)" % [stood, hush.position])
	await ctx.physics_frames(60)
	ctx.check(ledge.position != at and hush.is_on_floor(), "It should glide on, with her on it")


func test_she_rests_before_the_next_silence(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var hush: Sister = room.get_node("Hush")
	var silence: SilenceAbility = hush.get_node("Silence")
	var calls: Array[int] = [0]
	silence.silenced.connect(func() -> void: calls[0] += 1)
	await ctx.tap_key(KEY_L)
	ctx.check(hush.get_sprite().animation == &"silence", "She should put a finger to her lips, got %s" % hush.get_sprite().animation)
	await ctx.physics_frames(60)
	await ctx.tap_key(KEY_L)
	ctx.check(calls[0] == 1, "She should not manage it again after a second")
	# Off stage and back: her rest goes on.
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(125)
	await ctx.tap_key(KEY_Q)
	await ctx.physics_frames(4)
	ctx.check(silence.is_ready(), "Three seconds later she should be ready, even after a swap")
	await ctx.tap_key(KEY_L)
	ctx.check(calls[0] == 2, "The next one should work")


func test_silence_in_the_air_keeps_her_moving(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var hush: Sister = room.get_node("Hush")
	ctx.press_key(KEY_D)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(8)
	var x: float = hush.position.x
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(4)
	ctx.release_key(KEY_SPACE)
	ctx.release_key(KEY_D)
	ctx.check(not hush.is_on_floor() and hush.position.x > x + 10.0, "She should keep flying")


func test_a_pause_holds_the_silence(ctx: TestContext) -> void:
	var room: Node = await _room(ctx)
	var hush: Sister = room.get_node("Hush")
	var bot: Node2D = _spawn(room, "res://scenes/enemies/patrol_bot.tscn", hush.position + Vector2(48, 14))
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(16)
	ctx.tree.paused = true
	await ctx.physics_frames(150)
	ctx.tree.paused = false
	ctx.check(_stoppable(bot).is_stopped(), "Pausing should not use up the silence")
	ctx.check(not hush.get_node("Silence").is_ready(), "Pausing should not count as rest")


func test_bosses_do_not_stop(ctx: TestContext) -> void:
	for path in ["guardian_bot", "harbor_crane", "neon_billboard", "hush"]:
		var boss: Node = load("res://scenes/enemies/%s.tscn" % path).instantiate()
		ctx.check(boss.find_children("*", "Stoppable", true, false).is_empty(), "%s should have nothing to stop" % path)
		boss.free()
	await ctx.physics_frames(1)
