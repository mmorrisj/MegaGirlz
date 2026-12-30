extends RefCounted
## The last room: how the fight starts, starts over, and ends the stage.

const State := Hush.State


func test_walking_in_seals_the_room_and_wakes_her(ctx: TestContext) -> void:
	var level: Node = await HushFight.enter(ctx, 0, 4230)
	var hush: Hush = HushFight.boss(level)
	var arena: BossArena = level.get_node("BossArena")
	(arena.get_node("Trigger") as Area2D).monitoring = true
	ctx.check(hush.is_dormant() and hush.is_on_floor(), "She should wait, standing")
	ctx.press_key(KEY_D)
	for i in 300:
		await ctx.physics_frames(1)
		if arena.state == BossArena.State.FIGHTING:
			break
	ctx.release_key(KEY_D)
	await ctx.physics_frames(60)
	ctx.check(not hush.is_dormant(), "Walking in should start the fight")
	var rooms: RoomCamera = level.get_node("RoomCamera")
	ctx.check(rooms.current_room.name == &"HushArena" and rooms.current_room.camera_right - rooms.current_room.camera_left == 480, "The fight should be one fixed screen")
	await ctx.tap_key(KEY_A, 120)
	ctx.check(HushFight.who(level).global_position.x > 4264.0, "The gate should hold her in")


func test_she_stays_inside_her_room(ctx: TestContext) -> void:
	var level: Node = await HushFight.enter(ctx, 0, 4290)
	var hush: Hush = HushFight.boss(level)
	hush.get_health().take_damage(14)
	hush.start_fight()
	for i in 1200:
		await ctx.physics_frames(1)
		if i % 200 == 0:
			HushFight.who(level).global_position.x = 4290.0 if i % 400 == 0 else 4700.0
		ctx.check(hush.global_position.x > 4276.0 and hush.global_position.x < 4706.0 and hush.global_position.y < HushFight.FLOOR_Y - 15.0, "She should stay in the room (%s)" % hush.global_position)


func test_a_wipe_starts_the_fight_over(ctx: TestContext) -> void:
	var level: Node = await HushFight.enter(ctx, 0, 4400)
	var hush: Hush = HushFight.boss(level)
	var arena: BossArena = level.get_node("BossArena")
	var party: Party = level.get_node("Party")
	party.respawn_point = Vector2(3968, HushFight.FLOOR_Y - 20.0)
	arena._on_trigger_body_entered(party.get_active())
	await ctx.physics_frames(60)
	hush._hurtbox.receive_hit(20, Vector2.ZERO)
	HushFight.warn(hush, Hush.Style.EVIE)
	await HushFight.until(ctx, hush, State.THROW)
	party.respawn_team()
	await ctx.physics_frames(5)
	ctx.check(hush.is_dormant() and HushFight.lost(hush.get_health()) == 0, "She should be asleep again, at full health")
	ctx.check(not (hush.get_node("Visual") as HushVisual).is_cracked() and not hush.get_node("Marker").visible, "with a whole mask and nothing announced")
	ctx.check(level.get_children().filter(func(node: Node) -> bool: return node is Projectile).is_empty(), "Her stars should be gone")
	ctx.check(absf(hush.global_position.x - 4640.0) < 1.0 and not arena.get_node("LeftGate").is_closed(), "back in her place, with the way in open")


func test_beaten_she_kneels_and_the_stage_is_won(ctx: TestContext) -> void:
	var level: Node = await HushFight.enter(ctx, 0, 4500, true)
	var hush: Hush = HushFight.boss(level)
	var visual: HushVisual = hush.get_node("Visual")
	var counts: Array[int] = [0, 0]
	level.connect("cleared", func() -> void: counts[0] += 1)
	level.connect("finished", func() -> void: counts[1] += 1)
	level.set("finish_delay", 0.2)
	(level.get_node("BossArena") as BossArena)._on_trigger_body_entered(HushFight.who(level))
	await ctx.physics_frames(60)
	# In the air, over her mark: she should come down before she kneels.
	HushFight.warn(hush, Hush.Style.LUCY)
	await ctx.physics_frames(35)
	hush.get_health().take_damage(100)
	await ctx.physics_frames(50)
	ctx.check(is_instance_valid(hush) and hush.is_on_floor() and visual.pose == &"kneel", "She should kneel on the floor")
	ctx.check(visual.is_masked() and counts[0] == 0, "with her mask still on")
	ctx.check(not level.get_node("BossArena/LeftGate").is_closed(), "The gates should open")
	await ctx.physics_frames(60)
	ctx.check(not visual.is_masked(), "Then the mask should fall")
	ctx.check((level.get_node("HeartMachine") as HeartMachine).light == 0.0, "The Heart should wait for the sparks")
	await ctx.physics_frames(280)
	ctx.check(counts == ([1, 1] as Array[int]) and (level.get_node("FadeOut/Black") as ColorRect).color.a == 1.0, "The stage should fade out, clear and finish once (%s)" % [counts])
	ctx.check((level.get_node("HeartMachine") as HeartMachine).light == 1.0, "The Heart should be lit")
	ctx.check(HushFight.lost(HushFight.who(level).get_health()) == 0, "Nothing should have hurt her after that")
