extends RefCounted
## The turret bot: spots the active sister in range with a clear line of
## sight, charges (a warning), then fires a slow pellet straight at her.

const TURRET_SCENE: PackedScene = preload("res://scenes/enemies/turret_bot.tscn")
const PELLET_SCENE: PackedScene = preload("res://scenes/projectiles/energy_pellet.tscn")
const FLOOR_Y: float = 234.0  # enemy center when standing on the test room floor


func _spawn_turret(room: Node, at: Vector2) -> TurretBot:
	var turret: TurretBot = TURRET_SCENE.instantiate()
	turret.drop_chance = 0.0
	turret.position = at
	room.add_child(turret)
	return turret


func test_charges_then_fires_at_her(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	var turret: TurretBot = _spawn_turret(room, Vector2(gigi.global_position.x + 100.0, FLOOR_Y))
	# Directions, recorded at firing: a pellet is freed once it hits her.
	var shots: Array[Vector2] = []
	turret.fired.connect(func(pellet: Projectile) -> void: shots.append(pellet.direction))
	var charge_frame: int = -1
	var fire_frame: int = -1
	for frame in 150:
		await ctx.physics_frames(1)
		if charge_frame < 0 and turret.is_charging():
			charge_frame = frame
		if fire_frame < 0 and not shots.is_empty():
			fire_frame = frame
	ctx.check(charge_frame >= 0, "The turret should notice Gigi in range")
	ctx.check(fire_frame - charge_frame >= int(turret.charge_time * 60.0) - 1,
		"It should charge for a moment before firing (%d frames)" % (fire_frame - charge_frame))
	ctx.check(turret.facing == -1, "It should face Gigi")
	ctx.check(not shots.is_empty() and shots[0] == Vector2.LEFT, "The pellet should fly toward her")
	ctx.check(gigi.get_health().health < gigi.get_health().max_health, "The pellet should hit Gigi")


func test_no_shot_out_of_range(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	var turret: TurretBot = _spawn_turret(room, Vector2(gigi.global_position.x + 220.0, FLOOR_Y))
	var shots: Array[int] = [0]
	turret.fired.connect(func(_pellet: Projectile) -> void: shots[0] += 1)
	await ctx.physics_frames(120)
	ctx.check(shots[0] == 0 and not turret.is_charging(), "A sister out of range should not draw fire")


func test_no_shot_through_a_wall(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	# The step block (x 384-416) stands between them, within range.
	gigi.global_position = Vector2(350, 220)
	var turret: TurretBot = _spawn_turret(room, Vector2(432, FLOOR_Y))
	var shots: Array[int] = [0]
	turret.fired.connect(func(_pellet: Projectile) -> void: shots[0] += 1)
	await ctx.physics_frames(120)
	ctx.check(shots[0] == 0, "The turret should not shoot through a wall")


func test_two_slashes_destroy_it(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	var turret: TurretBot = _spawn_turret(room, Vector2(gigi.global_position.x + 30.0, FLOOR_Y))
	turret.charge_time = 100.0  # keep it from firing; this test is about melee
	var destroyed: Array[bool] = [false]
	turret.destroyed.connect(func() -> void: destroyed[0] = true)
	for i in 2:
		await ctx.tap_key(KEY_J)
		await ctx.physics_frames(50)
	ctx.check(destroyed[0], "Two slashes should destroy the turret")


func test_pellets_stop_at_walls(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	await ctx.physics_frames(5)
	var pellet: Projectile = PELLET_SCENE.instantiate()
	pellet.direction = Vector2.RIGHT
	pellet.position = Vector2(430, 230)  # the right wall starts at x 448
	room.add_child(pellet)
	await ctx.physics_frames(15)
	ctx.check(not is_instance_valid(pellet), "A pellet should stop at a wall")


func test_pellets_pass_an_invulnerable_sister(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	gigi.get_hurtbox().make_invulnerable(5.0)
	var pellet: Projectile = PELLET_SCENE.instantiate()
	pellet.direction = Vector2.LEFT
	pellet.position = gigi.global_position + Vector2(30, 8)
	room.add_child(pellet)
	await ctx.physics_frames(30)
	ctx.check(gigi.get_health().health == gigi.get_health().max_health, "An invulnerable sister should not be hurt")
	ctx.check(is_instance_valid(pellet) and pellet.global_position.x < gigi.global_position.x,
		"The pellet should fly on past her instead of stopping on her body")


func test_level_turrets_sit_on_the_ground(ctx: TestContext) -> void:
	var level: Node = ctx.load_room("res://scenes/levels/magic_cliffs.tscn")
	var turrets: Array = level.get_children().filter(func(n: Node) -> bool: return n is TurretBot)
	ctx.check(turrets.size() >= 1, "Magic Cliffs should have a turret")
	var start_y: Array = turrets.map(func(t: TurretBot) -> float: return t.global_position.y)
	await ctx.physics_frames(60)
	for i in turrets.size():
		var turret: TurretBot = turrets[i]
		ctx.check(turret.is_on_floor() and absf(turret.global_position.y - start_y[i]) < 4.0,
			"%s should sit on the ground (y %.0f -> %.0f)" % [turret.name, start_y[i], turret.global_position.y])


func test_sprite_follows_the_shot(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	var turret: TurretBot = _spawn_turret(room, Vector2(gigi.global_position.x + 100.0, FLOOR_Y))
	var body: AnimatedSprite2D = turret.get_node("Visual/Body")
	var glow: AnimatedSprite2D = turret.get_node("Visual/Glow")
	var calm_glow: float = glow.self_modulate.r
	ctx.check(body.animation == &"idle" and body.is_playing(), "Before it sees her, it should idle")
	var seen: Array[StringName] = []
	var charge_frames: Array[int] = []
	var brightest: float = 0.0
	for i in 90:
		await ctx.physics_frames(1)
		if seen.is_empty() or seen[-1] != body.animation:
			seen.append(body.animation)
		if body.animation == &"charge" and not charge_frames.has(body.frame):
			charge_frames.append(body.frame)
		brightest = maxf(brightest, glow.self_modulate.r)
		ctx.check(glow.animation == body.animation and glow.frame == body.frame, "The glow should follow the body")
	var expected: Array[StringName] = [&"idle", &"charge", &"fire", &"idle"]
	ctx.check(seen.slice(-4) == expected, "It should charge, fire, then idle again (%s)" % [seen])
	ctx.check(charge_frames == ([0, 1, 2, 3] as Array[int]), "The vents should light up one by one (%s)" % [charge_frames])
	ctx.check(brightest > calm_glow * 1.5, "The glow should brighten while it charges")
	ctx.check(is_equal_approx(glow.self_modulate.r, calm_glow), "and calm down after the shot")
