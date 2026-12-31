extends RefCounted
## Sunset Harbor's boss: a crane on a rail that slams its claw down and drops
## containers, in a room between the pier and the stage's door.

const LEVEL: String = "res://scenes/levels/sunset_harbor.tscn"
const DECK_Y: float = 208.0


## The level with a sister on stage at x, untouchable unless `hurtable`.
## `swaps` presses of E first (Evie is 1, Lucy 2).
func _at(ctx: TestContext, x: float, swaps: int = 0, hurtable: bool = false) -> Array:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(10)
	for i in swaps:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(20)
	var sister: Sister = (level.get_node("Party") as Party).get_active()
	if not hurtable:
		sister.get_hurtbox().make_invulnerable(100.0)
	sister.global_position = Vector2(x, 184)
	await ctx.physics_frames(10)
	return [level, sister, level.get_node("HarborCrane"), level.get_node("BossArena")]


func _until(ctx: TestContext, crane: HarborCrane, state: HarborCrane.State, frames: int = 600) -> bool:
	for i in frames:
		if crane.state == state:
			return true
		await ctx.physics_frames(1)
	return false


func test_walking_in_starts_the_fight_and_seals_the_room(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, 4100.0)
	var gigi: Sister = setup[1]
	var crane: HarborCrane = setup[2]
	var arena: BossArena = setup[3]
	ctx.check(crane.state == HarborCrane.State.DORMANT, "The crane should sleep until the fight")
	ctx.check(not crane.get_node("Claw/Hurtbox").receive_hit(1, Vector2.ZERO), "A sleeping crane should ignore hits")
	ctx.press_key(KEY_D)
	for i in 200:
		await ctx.physics_frames(1)
		if arena.state == BossArena.State.FIGHTING:
			break
	ctx.release_key(KEY_D)
	await ctx.physics_frames(60)  # its health bar fills first
	ctx.check(arena.state == BossArena.State.FIGHTING and crane.state != HarborCrane.State.DORMANT, "Walking in should wake it")
	ctx.check(arena.get_node("LeftGate").is_closed() and arena.get_node("RightGate").is_closed(), "Both gates should close")
	ctx.check(arena.get_node("BossHealthBar").visible, "Its health bar should appear")
	var room: CameraRoom = setup[0].get_node("RoomCamera/CraneArena")
	ctx.check(room.camera_right - room.camera_left == 480, "The fight should be one fixed screen")
	await ctx.tap_key(KEY_A, 60)
	ctx.check(gigi.global_position.x > 4128.0, "The left gate should hold her in")
	await ctx.tap_key(KEY_D, 200)
	ctx.check(gigi.global_position.x < 4512.0 and not setup[0].get_node("StageDoor").is_used, "The right gate should keep her from the door")


func test_it_warns_then_slams_where_it_stopped(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, 4250.0)
	var crane: HarborCrane = setup[2]
	crane.start_fight()
	ctx.check(await _until(ctx, crane, HarborCrane.State.WARN), "It should warn")
	var x: float = crane.global_position.x
	ctx.check(absf(x - 4250.0) < 6.0, "It should stop above her (at %.0f)" % x)
	ctx.check(crane.get_node("Visual/Beam").visible, "A beam should show where it will land")
	ctx.check(not crane.get_node("Claw/Hitbox").monitoring, "The warning itself should not hurt")
	var frames: int = 0
	while crane.state == HarborCrane.State.WARN and frames < 120:
		await ctx.physics_frames(1)
		frames += 1
	ctx.check(frames >= 30, "The warning should leave time to run clear (%d frames)" % frames)
	ctx.check(await _until(ctx, crane, HarborCrane.State.STUCK, 60), "The claw should stick in the deck")
	var tips: float = crane.get_node("Claw").global_position.y + crane.claw_length
	ctx.check(is_equal_approx(tips, DECK_Y) and is_equal_approx(crane.global_position.x, x), "It should land on the deck where it warned (tips %.1f)" % tips)
	await ctx.physics_frames(2)
	ctx.check(not crane.get_node("Claw/Hitbox").monitoring, "A stuck claw should be safe to approach")


func test_the_slam_hurts_but_running_clear_works(ctx: TestContext) -> void:
	for runs in [false, true]:
		var setup: Array = await _at(ctx, 4250.0, 0, true)
		var gigi: Sister = setup[1]
		var crane: HarborCrane = setup[2]
		crane.start_fight()
		await _until(ctx, crane, HarborCrane.State.WARN)
		if runs:
			ctx.press_key(KEY_D)
		await _until(ctx, crane, HarborCrane.State.STUCK, 90)
		if runs:
			ctx.release_key(KEY_D)
		await ctx.physics_frames(2)
		var lost: int = gigi.get_health().max_health - gigi.get_health().health
		ctx.check(lost == (0 if runs else 1), "%s should cost %d health (cost %d)" % ["Running clear" if runs else "Standing still", 0 if runs else 1, lost])


func test_it_fetches_a_container_and_drops_it_on_her(ctx: TestContext) -> void:
	for runs in [false, true]:
		var setup: Array = await _at(ctx, 4250.0, 0, true)
		var gigi: Sister = setup[1]
		var crane: HarborCrane = setup[2]
		var landed: Array[int] = [0]
		crane.container_landed.connect(func() -> void: landed[0] += 1)
		crane.start_fight()
		crane._fetch()
		ctx.check(await _until(ctx, crane, HarborCrane.State.CARRY), "It should come back with a container")
		ctx.check(absf(crane.global_position.x - 4352.0) > 240.0 + 24.0, "picked up out of sight (at %.0f)" % crane.global_position.x)
		ctx.check(crane.get_node("Visual/Beam").visible, "with a beam under it")
		ctx.check(await _until(ctx, crane, HarborCrane.State.DROP_WARN), "It should stop above her")
		ctx.check(absf(crane.global_position.x - gigi.global_position.x) < 6.0, "right above her")
		if runs:
			ctx.press_key(KEY_D)
		for i in 120:
			await ctx.physics_frames(1)
			if landed[0] > 0:
				break
		if runs:
			ctx.release_key(KEY_D)
		await ctx.physics_frames(2)
		ctx.check(landed[0] == 1 and not is_instance_valid(crane.get_container()), "The container should break on the deck")
		var lost: int = gigi.get_health().max_health - gigi.get_health().health
		ctx.check(lost == (0 if runs else 1), "%s should cost %d health (cost %d)" % ["Running clear" if runs else "Standing still", 0 if runs else 1, lost])


func test_it_alternates_and_gets_angry_at_half_health(ctx: TestContext) -> void:
	for angry in [false, true]:
		var setup: Array = await _at(ctx, 4250.0)
		var crane: HarborCrane = setup[2]
		var log: Array[String] = []
		crane.slammed.connect(func() -> void: log.append("slam"))
		crane.container_dropped.connect(func(_c: CraneContainer) -> void: log.append("container"))
		crane.start_fight()
		if angry:
			crane.get_health().take_damage(crane.get_health().max_health / 2)
			ctx.check(crane.warn_time_now() < crane.warn_time and crane.drop_warn_time_now() < crane.drop_warn_time, "Angry warnings should be shorter")
		ctx.check(crane.is_angry() == angry, "It should be angry only from half health down")
		for i in 1500:
			await ctx.physics_frames(1)
			if log.count("slam") == 2:
				break
		var want: String = "slam container container slam" if angry else "slam container slam"
		ctx.check(" ".join(log) == want, "Angry %s: expected '%s', got '%s'" % [angry, want, " ".join(log)])


## The claw stuck in the deck for a long time, right of the sister.
func _stuck(ctx: TestContext, swaps: int, gap: float) -> Array:
	var setup: Array = await _at(ctx, 4320.0 - gap, swaps)
	var crane: HarborCrane = setup[2]
	crane.start_fight()
	crane._slam()
	await _until(ctx, crane, HarborCrane.State.STUCK, 60)
	crane._state_left = 100.0
	await ctx.tap_key(KEY_D)
	await ctx.physics_frames(5)
	return setup


func test_a_normal_attack_on_the_stuck_claw_counts_once(ctx: TestContext) -> void:
	var setup: Array = await _stuck(ctx, 0, 36.0)
	var crane: HarborCrane = setup[2]
	var health: HealthComponent = crane.get_health()
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(15)
	ctx.check(health.max_health - health.health == 1, "A slash should do 1 damage (did %d)" % (health.max_health - health.health))
	ctx.check(crane.state == HarborCrane.State.STUCK, "and leave the claw stuck")


func test_gigi_rising_slash_shakes_the_stuck_claw_loose(ctx: TestContext) -> void:
	var setup: Array = await _stuck(ctx, 0, 30.0)
	var crane: HarborCrane = setup[2]
	var health: HealthComponent = crane.get_health()
	var weak: Array[StringName] = []
	crane.weak_point_hit.connect(func(attack: StringName) -> void: weak.append(attack))
	ctx.press_key(KEY_W)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(12)
	ctx.check(health.max_health - health.health == 6, "It should do 2 x 3 = 6 damage, once (did %d)" % (health.max_health - health.health))
	ctx.check(weak == ([&"rising_slash"] as Array[StringName]), "as a weakness hit (%s)" % [weak])
	ctx.check(crane.state == HarborCrane.State.RAISE, "and shake the claw loose")


func test_lucy_smash_shakes_the_stuck_claw_loose(ctx: TestContext) -> void:
	var setup: Array = await _stuck(ctx, 2, 12.0)
	var crane: HarborCrane = setup[2]
	var health: HealthComponent = crane.get_health()
	await ctx.tap_key(KEY_SPACE, 15)
	await ctx.physics_frames(4)
	await ctx.tap_key(KEY_SPACE, 6)
	await ctx.physics_frames(6)
	await ctx.tap_key(KEY_J)
	for i in 60:
		await ctx.physics_frames(1)
		if crane.state != HarborCrane.State.STUCK:
			break
	ctx.check(health.max_health - health.health == 6, "A smash should do 2 x 3 = 6 damage (did %d)" % (health.max_health - health.health))
	ctx.check(crane.state == HarborCrane.State.RAISE, "and shake the claw loose")


func test_evie_star_makes_it_drop_the_container_early(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, 4280.0, 1)
	var crane: HarborCrane = setup[2]
	var health: HealthComponent = crane.get_health()
	crane.start_fight()
	crane._fetch()
	await _until(ctx, crane, HarborCrane.State.CARRY)
	crane.carry_speed = 0.0
	crane.global_position.x = 4280.0 + 50.0
	await ctx.tap_key(KEY_D)
	ctx.press_key(KEY_W)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)
	ctx.release_key(KEY_D)
	ctx.release_key(KEY_W)
	for i in 40:
		await ctx.physics_frames(1)
		if health.health < health.max_health:
			break
	ctx.check(health.max_health - health.health == 2, "A star should do double damage while it carries (did %d)" % (health.max_health - health.health))
	ctx.check(crane.state == HarborCrane.State.PAUSE and crane.get_container().is_falling(), "and make it let go early")


func test_lucy_can_catch_both_gantry_points(ctx: TestContext) -> void:
	for name in ["GrapplePointGantryLeft", "GrapplePointGantryRight"]:
		var x: float = 4200.0 if name.ends_with("Left") else 4376.0
		var setup: Array = await _at(ctx, x, 2)
		var grapple: GrappleAbility = setup[1].get_node("Grapple")
		await ctx.tap_key(KEY_D)
		ctx.press_key(KEY_SPACE)
		await ctx.physics_frames(12)
		ctx.press_key(KEY_L)
		await ctx.physics_frames(2)
		ctx.check(grapple.is_attached() and grapple.get_anchor() == setup[0].get_node(name).global_position, "A jump should reach %s" % name)
		ctx.release_key(KEY_L)
		ctx.release_key(KEY_SPACE)


func test_beating_it_opens_the_way_to_the_door(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, 4220.0)
	var level: Node = setup[0]
	var crane: HarborCrane = setup[2]
	var arena: BossArena = setup[3]
	await ctx.physics_frames(2)
	arena._on_trigger_body_entered(setup[1])
	crane._fetch()
	await _until(ctx, crane, HarborCrane.State.CARRY)
	var container: CraneContainer = crane.get_container()
	crane.get_health().take_damage(crane.get_health().max_health)
	await ctx.physics_frames(30)
	ctx.check(not is_instance_valid(crane) and not is_instance_valid(container), "The crane and its container should be gone")
	ctx.check(arena.state == BossArena.State.CLEARED and not arena.get_node("BossHealthBar").visible, "The fight should be over")
	ctx.check(not level.get_node("ClearBanner").visible, "Stage clear should wait for the door")
	await ctx.tap_key(KEY_D, 170)
	ctx.check(level.get_node("StageDoor").is_used and level.get_node("ClearBanner").visible, "She should walk through the open gate to the door (x %.0f)" % setup[1].global_position.x)


func test_team_wipe_resets_the_fight(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, 4056.0)
	var level: Node = setup[0]
	var gigi: Sister = setup[1]
	var crane: HarborCrane = setup[2]
	var arena: BossArena = setup[3]
	var home: Vector2 = crane.global_position
	gigi.global_position.x = 4184.0
	await ctx.physics_frames(5)
	ctx.check(arena.state == BossArena.State.FIGHTING, "The fight should be on")
	crane.get_health().take_damage(5)
	crane._fetch()
	await _until(ctx, crane, HarborCrane.State.CARRY)
	(level.get_node("Party") as Party).respawn_team()
	await ctx.physics_frames(5)
	ctx.check(arena.state == BossArena.State.WAITING and not arena.get_node("LeftGate").is_closed(), "A wipe should reopen the room")
	ctx.check(absf(gigi.global_position.x - 4056.0) < 10.0, "The team should be back at the pier's checkpoint")
	ctx.check(crane.state == HarborCrane.State.DORMANT and crane.global_position == home, "The crane should be back asleep where it started")
	ctx.check(crane.get_health().health == crane.get_health().max_health and not is_instance_valid(crane.get_container()), "at full health, without its container")


## In the arena, with the fight on and both gates shut.
func _until_sealed(ctx: TestContext, swaps: int = 0, hurtable: bool = false) -> Array:
	var setup: Array = await _at(ctx, 4184.0, swaps, hurtable)
	var arena: BossArena = setup[3]
	for i in 200:
		if arena.state == BossArena.State.FIGHTING:
			break
		await ctx.physics_frames(1)
	await ctx.physics_frames(2)
	ctx.check(arena.get_node("LeftGate").is_closed() and arena.get_node("RightGate").is_closed(), "Setup: the gates should be shut")
	return setup


## Pressed against either gate she is still under the claw and the containers.
func _check_corner_is_not_safe(ctx: TestContext, key: Key) -> void:
	var setup: Array = await _until_sealed(ctx, 0, true)
	var gigi: Sister = setup[1]
	var crane: HarborCrane = setup[2]
	ctx.press_key(key)
	await ctx.physics_frames(170)
	ctx.release_key(key)
	var corner: Vector2 = gigi.global_position
	var hits: Array[int] = [0]
	gigi.get_health().damaged.connect(func(_amount: int, _left: int) -> void: hits[0] += 1)
	for attack: Signal in [crane.container_landed, crane.slammed]:
		gigi.get_health().restore()
		gigi.global_position = corner
		gigi.velocity = Vector2.ZERO
		hits[0] = 0
		var done: Array[bool] = [false]
		var mark := func(_what: Variant = null) -> void: done[0] = true
		attack.connect(mark)
		for i in 900:
			await ctx.physics_frames(1)
			if done[0]:
				break
		await ctx.physics_frames(3)
		ctx.check(done[0] and hits[0] == 1, "%s should hit her in the corner at %s (%d hits, crane at %.0f)" % [attack.get_name(), corner, hits[0], crane.global_position.x])


func test_the_left_corner_is_not_safe(ctx: TestContext) -> void:
	await _check_corner_is_not_safe(ctx, KEY_A)


func test_the_right_corner_is_not_safe(ctx: TestContext) -> void:
	await _check_corner_is_not_safe(ctx, KEY_D)


## However high Lucy's rope throws her, the closed gates keep her in.
func test_nobody_swings_over_the_gates(ctx: TestContext) -> void:
	var setup: Array = await _until_sealed(ctx, 2)
	var lucy: Sister = setup[1]
	var arena: BossArena = setup[3]
	var left: float = arena.get_node("LeftGate").global_position.x
	var right: float = arena.get_node("RightGate").global_position.x
	for side: int in [-1, 1]:
		lucy.global_position = Vector2(left + 24.0 if side < 0 else right - 24.0, -40.0)
		lucy.velocity = Vector2(side * 300.0, -200.0)
		ctx.press_key(KEY_A if side < 0 else KEY_D)
		await ctx.physics_frames(60)
		ctx.release_key(KEY_A if side < 0 else KEY_D)
		ctx.check(lucy.global_position.x > left and lucy.global_position.x < right, "The gate should stop her high up too (x %.0f)" % lucy.global_position.x)
