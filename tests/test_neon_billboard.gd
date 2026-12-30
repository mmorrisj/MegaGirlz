extends RefCounted
## Neon City's boss: a face that jumps between three hanging screens, in a
## room between the last roof and the stage's door.

const LEVEL: String = "res://scenes/levels/neon_city.tscn"
const ROOF_Y: float = -368.0
const MIDDLE: float = 3664.0

const State := NeonBillboard.State


## The level with a sister on the arena's roof at x, untouchable unless
## `hurtable`. `swaps` presses of E first (Evie is 1, Lucy 2). The room's
## trigger is off, so each test starts the fight itself.
func _at(ctx: TestContext, x: float, swaps: int = 0, hurtable: bool = false) -> Array:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(10)
	for i in swaps:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(20)
	(level.get_node("BossArena/Trigger") as Area2D).monitoring = false
	var sister: Sister = (level.get_node("Party") as Party).get_active()
	if not hurtable:
		sister.get_hurtbox().make_invulnerable(100.0)
	sister.global_position = Vector2(x, ROOF_Y - 22.0)
	await ctx.physics_frames(10)
	return [level, sister, level.get_node("NeonBillboard"), level.get_node("BossArena")]


func _until(ctx: TestContext, boss: NeonBillboard, state: NeonBillboard.State, frames: int = 600) -> bool:
	for i in frames:
		if boss.state == state:
			return true
		await ctx.physics_frames(1)
	return false


func _lost(sister: Sister) -> int:
	return sister.get_health().max_health - sister.get_health().health


func _damage(boss: NeonBillboard) -> int:
	return boss.get_health().max_health - boss.get_health().health


## Starts the fight with the wave next, so the glitch follows soon.
func _start_at_wave(boss: NeonBillboard) -> void:
	boss.start_fight()
	boss._bolts_left = 0


## A screen that has dropped and stays down, and how far its middle is.
func _dropped(ctx: TestContext, boss: NeonBillboard) -> float:
	_start_at_wave(boss)
	await _until(ctx, boss, State.GLITCH)
	boss._state_left = 100.0
	await ctx.physics_frames(100)  # The waves have run out.
	return boss.get_lit_screen().global_position.x


func test_walking_in_starts_the_fight_and_seals_the_room(ctx: TestContext) -> void:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(10)
	var gigi: Sister = level.get_node("Gigi")
	var boss: NeonBillboard = level.get_node("NeonBillboard")
	var arena: BossArena = level.get_node("BossArena")
	gigi.get_hurtbox().make_invulnerable(100.0)
	gigi.global_position = Vector2(3440, ROOF_Y - 22.0)
	await ctx.physics_frames(10)
	ctx.check(boss.state == State.DORMANT and boss.get_lit_screen() == null, "It should sleep, dark, until the fight")
	for screen in boss.get_screens():
		ctx.check(not screen.get_hurtbox().receive_hit(1, Vector2.ZERO), "A sleeping screen should ignore hits")
	ctx.press_key(KEY_D)
	for i in 200:
		await ctx.physics_frames(1)
		if arena.state == BossArena.State.FIGHTING:
			break
	ctx.release_key(KEY_D)
	await ctx.physics_frames(60)  # Its health bar fills first.
	ctx.check(arena.state == BossArena.State.FIGHTING and boss.state != State.DORMANT, "Walking in should wake it")
	ctx.check(arena.get_node("LeftGate").is_closed() and arena.get_node("RightGate").is_closed(), "Both gates should close")
	var room: CameraRoom = level.get_node("RoomCamera/BillboardArena")
	ctx.check(room.camera_right - room.camera_left == 480 and (level.get_node("RoomCamera") as RoomCamera).current_room == room, "The fight should be one fixed screen")
	await ctx.tap_key(KEY_A, 60)
	ctx.check(gigi.global_position.x > 3472.0, "The left gate should hold her in")
	await ctx.tap_key(KEY_D, 200)
	ctx.check(gigi.global_position.x < 3856.0 and not level.get_node("StageDoor").is_used, "The right gate should keep her from the door")


func test_the_beam_follows_her_then_locks(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, 3560.0)
	var sister: Sister = setup[1]
	var boss: NeonBillboard = setup[2]
	boss.start_fight()
	ctx.check(await _until(ctx, boss, State.AIM), "It should aim")
	ctx.check(boss.get_lit_screen() == boss.get_screens()[0], "from the screen nearest her")
	var first: Vector2 = boss.get_aim_end()
	await ctx.tap_key(KEY_D, 40)
	ctx.check(boss.state == State.AIM and boss.get_aim_end().x > first.x + 50.0, "The beam should follow her")
	ctx.check(boss.get_node("Beam").visible and not boss.get_node("BoltHitbox").monitoring, "The beam shows, and is harmless")
	await _until(ctx, boss, State.LOCKED)
	var locked: Vector2 = boss.get_aim_end()
	ctx.press_key(KEY_A)
	var frames: int = 0
	while boss.state == State.LOCKED and frames < 120:
		await ctx.physics_frames(1)
		frames += 1
	ctx.release_key(KEY_A)
	ctx.check(frames >= 28, "The lock should leave time to step aside (%d frames)" % frames)
	ctx.check(boss.state == State.BOLT and boss.get_aim_end() == locked, "The bolt should strike where it locked")
	ctx.check(absf(sister.global_position.x - locked.x) > 40.0, "She should have had time to get clear")


func test_the_bolt_hurts_but_stepping_aside_works(ctx: TestContext) -> void:
	for angry in [false, true]:
		for runs in [false, true]:
			var setup: Array = await _at(ctx, 3560.0, 0, true)
			var boss: NeonBillboard = setup[2]
			if angry:
				boss.get_health().take_damage(boss.get_health().max_health / 2)
			boss.start_fight()
			await _until(ctx, boss, State.LOCKED)
			if runs:
				ctx.press_key(KEY_D)
			await _until(ctx, boss, State.HOP, 90)
			if runs:
				ctx.release_key(KEY_D)
			var want: int = 0 if runs else 1
			ctx.check(_lost(setup[1]) == want, "Angry %s, runs %s: the bolt should cost %d (cost %d)" % [angry, runs, want, _lost(setup[1])])


func test_the_wave_can_be_jumped_or_waited_out_on_a_sign(ctx: TestContext) -> void:
	for way: String in ["stand", "jump", "sign"]:
		var setup: Array = await _at(ctx, 3604.0 if way == "sign" else 3510.0, 0, true)
		var level: Node = setup[0]
		var sister: Sister = setup[1]
		var boss: NeonBillboard = setup[2]
		if way == "sign":
			(level.get_node("NeonSignArenaLeft") as NeonSign).lit_time = 100.0
			sister.global_position.y = -424.0 - 22.0
		_start_at_wave(boss)
		ctx.check(await _until(ctx, boss, State.WAVE_WARN), "It should warn before the wave")
		ctx.check(boss.get_node("RoofGlow").visible and is_equal_approx(boss.get_node("RoofGlow").global_position.y, ROOF_Y), "with a glow on the roof where it starts")
		await _until(ctx, boss, State.DROP)
		var waves: Array[Node] = level.find_children("*", "LightWave", false, false)
		ctx.check(waves.size() == 2, "Two waves should run, one each way (%d)" % waves.size())
		var jumped: bool = false
		for i in 170:
			await ctx.physics_frames(1)
			for wave in waves:
				if is_instance_valid(wave) and way == "jump" and not jumped and absf(wave.global_position.x - sister.global_position.x) < 34.0:
					jumped = true
					ctx.press_key(KEY_SPACE)
		ctx.release_key(KEY_SPACE)
		var want: int = 1 if way == "stand" else 0
		ctx.check(_lost(sister) == want, "%s: the wave should cost %d (cost %d)" % [way, want, _lost(sister)])
		ctx.check(level.find_children("*", "LightWave", false, false).is_empty(), "The waves should end at the arena's edges")


func test_a_turn_and_the_angry_one(ctx: TestContext) -> void:
	for angry in [false, true]:
		var setup: Array = await _at(ctx, MIDDLE)
		var boss: NeonBillboard = setup[2]
		var log: Array[String] = []
		var lit: Array[BillboardScreen] = []
		boss.struck.connect(func() -> void: log.append("bolt"))
		boss.glitched.connect(func() -> void: log.append("glitch"))
		boss.warned.connect(func() -> void: lit.append(boss.get_lit_screen()))
		if angry:
			boss.get_health().take_damage(boss.get_health().max_health / 2)
			ctx.check(boss.lock_time_now() < boss.lock_time and boss.wave_warn_time_now() < boss.wave_warn_time, "Angry warnings should be shorter")
		boss.start_fight()
		for i in 1500:
			await ctx.physics_frames(1)
			if log.count("glitch") == 2:
				break
		var want: String = "bolt bolt glitch bolt bolt glitch" if angry else "bolt glitch bolt glitch"
		ctx.check(" ".join(log) == want, "Angry %s: expected '%s', got '%s'" % [angry, want, " ".join(log)])
		for i in range(1, lit.size()):
			ctx.check(lit[i] != lit[i - 1], "The face should never light the same screen twice running")


func test_every_sister_can_hit_the_dropped_screen_from_the_roof(ctx: TestContext) -> void:
	for turns in 3:
		var setup: Array = await _at(ctx, MIDDLE, turns)
		var sister: Sister = setup[1]
		var boss: NeonBillboard = setup[2]
		var x: float = await _dropped(ctx, boss)
		sister.global_position = Vector2(x - 60.0, ROOF_Y - 22.0)
		await ctx.tap_key(KEY_D)
		await ctx.physics_frames(4)
		await ctx.tap_key(KEY_J)
		await ctx.physics_frames(25)
		ctx.check(sister.is_on_floor() and _damage(boss) == 1, "%s should do 1 damage from the roof (did %d)" % [sister.name, _damage(boss)])
		ctx.check(boss.state == State.GLITCH, "and leave it down")


func test_dark_screens_ignore_hits_and_touching_one_is_safe(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, MIDDLE, 0, true)
	var sister: Sister = setup[1]
	var boss: NeonBillboard = setup[2]
	var x: float = await _dropped(ctx, boss)
	sister.get_health().restore()
	for screen in boss.get_screens():
		var counts: bool = screen.get_hurtbox().receive_hit(1, Vector2.ZERO)
		ctx.check(counts == (screen == boss.get_lit_screen()), "Only the lit screen should take hits")
	sister.global_position = Vector2(x, ROOF_Y - 40.0)
	await ctx.physics_frames(30)
	ctx.check(_lost(sister) == 0, "Touching a screen should not hurt")


func test_gigi_rising_slash_stops_the_bolt(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, 3540.0)
	var boss: NeonBillboard = setup[2]
	var struck: Array[int] = [0]
	boss.struck.connect(func() -> void: struck[0] += 1)
	boss.start_fight()
	await _until(ctx, boss, State.AIM)
	ctx.press_key(KEY_W)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)
	ctx.release_key(KEY_W)
	await ctx.physics_frames(30)
	ctx.check(_damage(boss) == 6, "It should do 2 x 3 = 6 damage, once (did %d)" % _damage(boss))
	ctx.check(struck[0] == 0 and not boss.get_node("Beam").visible, "and stop the bolt")
	await _until(ctx, boss, State.WAVE_WARN, 120)
	ctx.check(boss.state == State.WAVE_WARN and struck[0] == 0, "It should go on to the wave")


func test_evie_star_stops_the_bolt(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, 3544.0, 1)
	var boss: NeonBillboard = setup[2]
	boss.start_fight()
	await _until(ctx, boss, State.AIM)
	ctx.press_key(KEY_W)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)
	ctx.release_key(KEY_W)
	await ctx.physics_frames(30)
	ctx.check(_damage(boss) == 2, "A star thrown up should do double damage while it aims (did %d)" % _damage(boss))
	ctx.check(boss.state == State.HOP or boss.state == State.WAVE_WARN, "and stop the bolt")


func test_lucy_smash_sends_the_dropped_screen_back_up(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, MIDDLE, 2)
	var lucy: Sister = setup[1]
	var boss: NeonBillboard = setup[2]
	var x: float = await _dropped(ctx, boss)
	lucy.global_position = Vector2(x, ROOF_Y - 22.0)
	await ctx.physics_frames(5)
	await ctx.tap_key(KEY_SPACE, 15)
	await ctx.physics_frames(4)
	await ctx.tap_key(KEY_SPACE, 12)
	await ctx.physics_frames(6)
	await ctx.tap_key(KEY_J)
	for i in 60:
		await ctx.physics_frames(1)
		if boss.state != State.GLITCH:
			break
	ctx.check(_damage(boss) == 6, "A smash should do 2 x 3 = 6 damage (did %d)" % _damage(boss))
	ctx.check(boss.state == State.RISE, "and send the screen back up")


func test_weaknesses_only_count_at_their_moment(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, MIDDLE)
	var boss: NeonBillboard = setup[2]
	await _dropped(ctx, boss)
	ctx.check(boss._weakness_multiplier(&"smash") == 3 and boss._weakness_multiplier(&"rising_slash") == 1 and boss._weakness_multiplier(&"shuriken") == 1, "Dropped: only the smash")
	boss._begin_turn()
	await _until(ctx, boss, State.AIM)
	ctx.check(boss._weakness_multiplier(&"smash") == 1 and boss._weakness_multiplier(&"rising_slash") == 3 and boss._weakness_multiplier(&"shuriken") == 2, "Aiming: only the rising slash and the shuriken")
	ctx.check(boss._weakness_multiplier(&"air_slash") == 1, "The air slash is never one")


func test_beating_it_opens_the_way_to_the_door(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, 3740.0)
	var level: Node = setup[0]
	var boss: NeonBillboard = setup[2]
	var arena: BossArena = setup[3]
	arena._on_trigger_body_entered(setup[1])
	await ctx.physics_frames(80)
	_start_at_wave(boss)
	boss._bolts_left = 0
	await _until(ctx, boss, State.DROP)
	boss.get_health().take_damage(boss.get_health().max_health)
	await ctx.physics_frames(30)
	ctx.check(not is_instance_valid(boss) and level.find_children("*", "LightWave", false, false).is_empty(), "The boss and its waves should be gone")
	ctx.check(arena.state == BossArena.State.CLEARED and not arena.get_node("BossHealthBar").visible, "The fight should be over")
	ctx.check(not level.get_node("ClearBanner").visible, "Stage clear should wait for the door")
	await ctx.tap_key(KEY_D, 120)
	ctx.check(level.get_node("StageDoor").is_used and level.get_node("ClearBanner").visible, "She should walk through the open gate to the door (x %.0f)" % setup[1].global_position.x)


func test_team_wipe_resets_the_fight(ctx: TestContext) -> void:
	var setup: Array = await _at(ctx, 3416.0)
	var level: Node = setup[0]
	var gigi: Sister = setup[1]
	var boss: NeonBillboard = setup[2]
	var arena: BossArena = setup[3]
	gigi.global_position.x = 3528.0
	await ctx.physics_frames(5)
	arena._on_trigger_body_entered(gigi)
	_start_at_wave(boss)
	await _until(ctx, boss, State.GLITCH)
	boss.get_health().take_damage(5)
	(level.get_node("Party") as Party).respawn_team()
	await ctx.physics_frames(5)
	ctx.check(arena.state == BossArena.State.WAITING and not arena.get_node("LeftGate").is_closed(), "A wipe should reopen the room")
	ctx.check(absf(gigi.global_position.x - 3416.0) < 10.0, "The team should be back at the checkpoint outside (x %.0f)" % gigi.global_position.x)
	ctx.check(boss.state == State.DORMANT and boss.get_lit_screen() == null, "It should be asleep and dark")
	for screen in boss.get_screens():
		ctx.check(is_equal_approx(screen.position.y, 0.0), "with every screen back up")
	ctx.check(boss.get_health().health == boss.get_health().max_health and level.find_children("*", "LightWave", false, false).is_empty(), "at full health, its waves gone")


func test_the_face_never_flashes_fast(ctx: TestContext) -> void:
	var frames: SpriteFrames = load("res://assets/enemies/neon_billboard/face_frames.tres")
	for animation in frames.get_animation_names():
		ctx.check(frames.get_animation_speed(animation) <= 3.0, "%s changes more than 3 times a second, which can be harmful" % animation)
