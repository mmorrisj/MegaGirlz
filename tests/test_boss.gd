extends RefCounted
## The Magic Cliffs boss: a room at the end of the stage that seals itself
## when the active sister walks in, and a GuardianBot that alternates
## pellet volleys and leaps until it is beaten.

const LEVEL: String = "res://scenes/levels/magic_cliffs.tscn"


## Gigi just outside the trigger, settled on the plateau, made untouchable
## so knockback never disturbs a test that isn't about getting hurt.
func _at_arena(ctx: TestContext) -> Array:
	var level: Node = ctx.load_room(LEVEL)
	var gigi: Sister = level.get_node("Gigi")
	await ctx.physics_frames(2)
	gigi.global_position = Vector2(1150, 90)
	gigi.get_hurtbox().make_invulnerable(100.0)
	await ctx.physics_frames(20)
	return [level, gigi, level.get_node("BossArena"), level.get_node("GuardianBot")]


func _until_pan_done(ctx: TestContext, arena: BossArena) -> void:
	var pan: CameraLimitsPan = arena.get_node("CameraPan")
	for i in 300:
		if not pan.is_panning():
			return
		await ctx.physics_frames(1)


func _enter(ctx: TestContext) -> void:
	await ctx.tap_key(KEY_D, 25)
	await ctx.physics_frames(2)


func test_boss_sleeps_until_the_fight(ctx: TestContext) -> void:
	var setup: Array = await _at_arena(ctx)
	var arena: BossArena = setup[2]
	var boss: GuardianBot = setup[3]
	ctx.check(arena.state == BossArena.State.WAITING, "The room should wait for her")
	ctx.check(boss.state == GuardianBot.State.DORMANT, "The boss should sleep until the fight")
	ctx.check(not boss.get_node("Hurtbox").receive_hit(1, Vector2.ZERO), "A sleeping boss should ignore hits")
	ctx.check(boss.get_health().health == boss.get_health().max_health, "It should be at full health")


func test_walking_in_seals_the_room(ctx: TestContext) -> void:
	var setup: Array = await _at_arena(ctx)
	var level: Node = setup[0]
	var gigi: Sister = setup[1]
	var arena: BossArena = setup[2]
	var boss: GuardianBot = setup[3]
	var camera: Camera2D = level.get_node("Camera2D")
	await _enter(ctx)
	ctx.check(arena.state == BossArena.State.FIGHTING, "Crossing the trigger should start the fight")
	ctx.check(boss.state != GuardianBot.State.DORMANT, "The boss should wake up")
	ctx.check(arena.get_node("LeftGate").is_closed() and arena.get_node("RightGate").is_closed(), "Both gates should close")
	await _until_pan_done(ctx, arena)
	ctx.check(camera.limit_left == arena.camera_left and camera.limit_right == arena.camera_right, "The camera should lock to the room")
	ctx.check(arena.get_node("BossHealthBar").visible, "The boss health bar should appear")
	# She can't walk back out.
	await ctx.tap_key(KEY_A, 60)
	ctx.check(gigi.global_position.x > 1128.0, "The left gate should block her (x %.0f)" % gigi.global_position.x)


func test_boss_fires_volleys_and_leaps_at_her(ctx: TestContext) -> void:
	var setup: Array = await _at_arena(ctx)
	var gigi: Sister = setup[1]
	var boss: GuardianBot = setup[3]
	var shots: Array[int] = [0]
	var landings: Array[int] = [0]
	boss.fired.connect(func(_p: Projectile) -> void: shots[0] += 1)
	boss.landed.connect(func() -> void: landings[0] += 1)
	var start_x: float = boss.global_position.x
	await _enter(ctx)
	for i in 300:
		await ctx.physics_frames(1)
		if landings[0] > 0:
			break
	ctx.check(shots[0] == boss.volley_count, "It should open with a %d-shot volley (fired %d)" % [boss.volley_count, shots[0]])
	ctx.check(landings[0] == 1, "Then it should leap and land")
	ctx.check(boss.global_position.x < start_x - 60.0, "The leap should carry it toward her (moved %.0f)" % (boss.global_position.x - start_x))
	ctx.check(boss.is_on_floor(), "It should land on the floor (y %.0f, Gigi at %.0f)" % [boss.global_position.y, gigi.global_position.y])


func test_boss_gets_angry_at_half_health(ctx: TestContext) -> void:
	var setup: Array = await _at_arena(ctx)
	var boss: GuardianBot = setup[3]
	await _enter(ctx)
	ctx.check(not boss.is_angry(), "It should start calm")
	boss.get_health().take_damage(boss.get_health().max_health / 2)
	ctx.check(boss.is_angry(), "At half health it should get angry")
	var shots: Array[int] = [0]
	boss.fired.connect(func(_p: Projectile) -> void: shots[0] += 1)
	for i in 200:
		await ctx.physics_frames(1)
		if boss.state == GuardianBot.State.LEAP:
			break
	ctx.check(shots[0] == boss.angry_volley_count, "An angry volley should have %d shots (fired %d)" % [boss.angry_volley_count, shots[0]])


func test_beating_the_boss_clears_the_stage(ctx: TestContext) -> void:
	var setup: Array = await _at_arena(ctx)
	var level: Node = setup[0]
	var arena: BossArena = setup[2]
	var boss: GuardianBot = setup[3]
	var camera: Camera2D = level.get_node("Camera2D")
	var limit_right: int = camera.limit_right
	await _enter(ctx)
	boss.get_health().take_damage(boss.get_health().max_health)
	await ctx.physics_frames(3)
	await _until_pan_done(ctx, arena)
	ctx.check(not is_instance_valid(boss), "The boss should be destroyed")
	ctx.check(arena.state == BossArena.State.CLEARED, "The stage should be clear")
	ctx.check(not arena.get_node("LeftGate").is_closed() and not arena.get_node("RightGate").is_closed(), "The gates should open")
	ctx.check(camera.limit_right == limit_right, "The camera should be free again")
	ctx.check(arena.get_node("ClearBanner").visible, "It should say Stage Clear")
	var label: PixelLabel = arena.get_node("ClearBanner/Label")
	ctx.check(label.text == "STAGE CLEAR" and label.pixel_scale >= 1, "The banner should use the pixel font")
	ctx.check(not arena.get_node("BossHealthBar").visible, "The boss bar should go away")


func test_team_wipe_resets_the_fight(ctx: TestContext) -> void:
	var setup: Array = await _at_arena(ctx)
	var level: Node = setup[0]
	var arena: BossArena = setup[2]
	var boss: GuardianBot = setup[3]
	var home: Vector2 = boss.global_position
	await _enter(ctx)
	boss.get_health().take_damage(5)
	await ctx.physics_frames(120)
	(level.get_node("Party") as Party).respawn_team()
	await ctx.physics_frames(2)
	ctx.check(arena.state == BossArena.State.WAITING, "A wipe should reopen the room for another try")
	ctx.check(not arena.get_node("LeftGate").is_closed(), "The gate should open")
	ctx.check(boss.state == GuardianBot.State.DORMANT, "The boss should go back to sleep")
	ctx.check(boss.get_health().health == boss.get_health().max_health, "The boss should be back to full health")
	ctx.check(boss.global_position.distance_to(home) < 2.0, "The boss should be back where it started")


func test_sprites_follow_the_fight(ctx: TestContext) -> void:
	var setup: Array = await _at_arena(ctx)
	var boss: GuardianBot = setup[3]
	var body: AnimatedSprite2D = boss.get_node("Visual/Body")
	var stripes: AnimatedSprite2D = boss.get_node("Visual/Stripes")
	var glow: AnimatedSprite2D = boss.get_node("Visual/Glow")
	ctx.check(body.animation == &"idle", "Asleep, it should idle (got %s)" % body.animation)
	var calm_glow: float = glow.self_modulate.r
	var calm_stripes: Color = stripes.self_modulate
	await _enter(ctx)
	var seen: Dictionary = {}
	var brightest: float = 0.0
	for i in 300:
		await ctx.physics_frames(1)
		seen[body.animation] = true
		brightest = maxf(brightest, glow.self_modulate.r)
		ctx.check(stripes.animation == body.animation and glow.animation == body.animation,
			"The overlays should show the body's animation")
		if boss.state == GuardianBot.State.LEAP and boss.velocity.y > 0.0:
			break
	for pose in [&"charge", &"fire", &"rise", &"fall"]:
		ctx.check(seen.has(pose), "The fight should show the %s pose (saw %s)" % [pose, seen.keys()])
	ctx.check(brightest > calm_glow * 1.5, "The glow should brighten while a volley charges")
	ctx.check(stripes.self_modulate == calm_stripes, "Calm, the stripes keep their color")
	boss.get_health().take_damage(boss.get_health().max_health / 2)
	await ctx.physics_frames(1)
	ctx.check(stripes.self_modulate != calm_stripes and stripes.self_modulate.r > stripes.self_modulate.b,
		"Angry, the shoulder stripes should turn red")


func test_hits_flash_the_boss_sprite(ctx: TestContext) -> void:
	var setup: Array = await _at_arena(ctx)
	var boss: GuardianBot = setup[3]
	var body: AnimatedSprite2D = boss.get_node("Visual/Body")
	await _enter(ctx)
	boss.get_node("Hurtbox").receive_hit(1, Vector2.ZERO)
	ctx.check(body.self_modulate.r > 1.5, "A hit should flash the boss sprite")


## Where the view is centered, leaving out screen shake (camera offset).
func _view_x(camera: Camera2D) -> float:
	return camera.get_screen_center_position().x - camera.offset.x


## The largest move of the view between two physics frames over `frames`.
func _biggest_camera_step(ctx: TestContext, camera: Camera2D, frames: int) -> float:
	var last: float = _view_x(camera)
	var biggest: float = 0.0
	for i in frames:
		await ctx.physics_frames(1)
		var now: float = _view_x(camera)
		biggest = maxf(biggest, absf(now - last))
		last = now
	return biggest


func test_camera_pans_into_and_out_of_the_room(ctx: TestContext) -> void:
	var setup: Array = await _at_arena(ctx)
	var level: Node = setup[0]
	var gigi: Sister = setup[1]
	var arena: BossArena = setup[2]
	var boss: GuardianBot = setup[3]
	var camera: Camera2D = level.get_node("Camera2D")
	var limit_right: int = camera.limit_right
	ctx.press_key(KEY_D)
	var step_in: float = await _biggest_camera_step(ctx, camera, 25)
	ctx.release_key(KEY_D)
	step_in = maxf(step_in, await _biggest_camera_step(ctx, camera, 30))
	ctx.check(arena.state == BossArena.State.FIGHTING, "The fight should have started")
	ctx.check(step_in <= 8.0, "Locking the room should pan, not jump (biggest step %.0f px)" % step_in)
	ctx.check(camera.limit_left == arena.camera_left and camera.limit_right == arena.camera_right,
		"The pan should end on the room's limits")
	# Win standing near the right edge, far from where the open camera wants
	# to be: unlocking used to jump the view there in one frame.
	gigi.global_position = Vector2(1440, 90)
	await ctx.physics_frames(10)
	boss.get_health().take_damage(boss.get_health().max_health)
	var step_out: float = await _biggest_camera_step(ctx, camera, 60)
	ctx.check(step_out <= 8.0, "Unlocking should pan too (biggest step %.0f px)" % step_out)
	await _until_pan_done(ctx, arena)
	ctx.check(camera.limit_right == limit_right, "The stage's own limits should come back")
	ctx.check(absf(_view_x(camera) - gigi.global_position.x) <= 1.0,
		"The camera should end up following her again")
