extends RefCounted
## Each sister has a weakness to exploit on the Magic Cliffs boss:
## Lucy's smash (any time), Evie's shuriken into the charging cannon, and
## Gigi's dash while it is dazed after a landing. Gigi's dash is an attack
## everywhere, like Evie's slide.

const LEVEL: String = "res://scenes/levels/magic_cliffs.tscn"
const PATROL_BOT: PackedScene = preload("res://scenes/enemies/patrol_bot.tscn")


## The boss awake and holding still (a long rest), with `sister_name` on
## stage `gap` px to its left, standing on the floor and untouchable.
func _fight(ctx: TestContext, sister_name: String, gap: float) -> Array:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	var swaps: int = {"Gigi": 0, "Evie": 1, "Lucy": 2}[sister_name]
	for i in swaps:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(16)  # past the swap cooldown
	var sister: Sister = level.get_node(sister_name)
	ctx.check(level.get_node("Party").get_active() == sister, "%s should be on stage" % sister_name)
	sister.get_hurtbox().make_invulnerable(100.0)
	var boss: GuardianBot = level.get_node("GuardianBot")
	sister.global_position = Vector2(boss.global_position.x - gap, 1112)
	await ctx.physics_frames(20)
	boss.start_fight()
	boss._state_left = 100.0  # rest: no attacks unless a test sets one up
	await ctx.physics_frames(3)
	return [level, sister, boss]


func _until_hittable(ctx: TestContext, boss: GuardianBot) -> void:
	for i in 300:
		if not boss.get_node("Hurtbox").is_invulnerable():
			return
		await ctx.physics_frames(1)


func test_lucy_smash_does_triple_damage(ctx: TestContext) -> void:
	var setup: Array = await _fight(ctx, "Lucy", 4.0)
	var boss: GuardianBot = setup[2]
	var health: HealthComponent = boss.get_health()
	var weak: Array[StringName] = []
	boss.weak_point_hit.connect(func(attack: StringName) -> void: weak.append(attack))
	var before: int = health.health
	# Double jump above it, then smash down onto its head.
	await ctx.tap_key(KEY_SPACE, 15)
	await ctx.physics_frames(4)
	await ctx.tap_key(KEY_SPACE, 6)
	await ctx.physics_frames(6)
	await ctx.tap_key(KEY_X)
	await ctx.physics_frames(30)
	ctx.check(before - health.health == 6, "A smash should do 2 x 3 = 6 damage (did %d)" % (before - health.health))
	ctx.check(weak == [&"smash"], "It should count as a weakness hit (%s)" % [weak])


func test_evie_shuriken_jams_the_charging_cannon(ctx: TestContext) -> void:
	var setup: Array = await _fight(ctx, "Evie", 120.0)
	var boss: GuardianBot = setup[2]
	var health: HealthComponent = boss.get_health()
	var shots: Array[int] = [0]
	boss.fired.connect(func(_p: Projectile) -> void: shots[0] += 1)
	# Outside a charge, a shuriken is an ordinary hit.
	var before: int = health.health
	await ctx.tap_key(KEY_J)
	for i in 40:
		await ctx.physics_frames(1)
		if health.health < before:
			break
	ctx.check(before - health.health == 1, "Outside a charge a shuriken does 1 (did %d)" % (before - health.health))
	await _until_hittable(ctx, boss)
	# Now it charges a volley at her; the shuriken goes into the cannon.
	boss._set_facing(-1)
	boss.state = GuardianBot.State.CHARGE
	boss._state_left = 10.0
	before = health.health
	await ctx.tap_key(KEY_J)
	for i in 40:
		await ctx.physics_frames(1)
		if health.health < before:
			break
	ctx.check(before - health.health == 2, "Into the charging cannon it should do 2 (did %d)" % (before - health.health))
	ctx.check(boss.state == GuardianBot.State.IDLE, "The shuriken should jam the volley")
	boss._state_left = 100.0
	await ctx.physics_frames(30)
	ctx.check(shots[0] == 0, "The jammed volley should never fire")


func test_gigi_dash_hits_hard_while_it_is_dazed(ctx: TestContext) -> void:
	var setup: Array = await _fight(ctx, "Gigi", 50.0)
	var gigi: Sister = setup[1]
	var boss: GuardianBot = setup[2]
	var health: HealthComponent = boss.get_health()
	gigi.get_hurtbox().make_invulnerable(0.0)
	gigi.get_hurtbox()._invulnerable_left = 0.0
	var gigi_health: int = gigi.get_health().health
	# Not dazed: an ordinary hit.
	var before: int = health.health
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(15)
	ctx.check(before - health.health == 1, "A dash through it should do 1 normally (did %d)" % (before - health.health))
	await _until_hittable(ctx, boss)
	gigi.global_position = Vector2(boss.global_position.x - 50.0, 1112)
	gigi._set_facing(1)
	await ctx.physics_frames(15)
	# Fresh from a landing it is dazed: its glow dims and the dash hits hard.
	boss._land()
	boss._state_left = 100.0
	await ctx.physics_frames(1)
	ctx.check(boss.is_dazed(), "A landing should leave it dazed")
	ctx.check(boss.get_node("Visual/Glow").self_modulate.r < boss.get_node("Visual").eye_color.r * 0.5, "Its visor should dim while dazed")
	before = health.health
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(15)
	ctx.check(before - health.health == 3, "A dash while it is dazed should do 3 (did %d)" % (before - health.health))
	ctx.check(gigi.get_health().health == gigi_health, "Dashing through it should not hurt Gigi")


func test_sword_has_no_special_effect(ctx: TestContext) -> void:
	var setup: Array = await _fight(ctx, "Gigi", 22.0)
	var boss: GuardianBot = setup[2]
	boss._land()
	boss._state_left = 100.0
	var hurtbox: Hurtbox = boss.get_node("Hurtbox")
	var before: int = boss.get_health().health
	hurtbox.receive_hit(1, Vector2.ZERO, &"sword")
	ctx.check(before - boss.get_health().health == 1, "Swords do ordinary damage, dazed or not")


func test_dash_is_an_attack_against_any_enemy(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	var bot: PatrolBot = PATROL_BOT.instantiate()
	bot.walk_speed = 0.0
	bot.position = Vector2(gigi.position.x + 40.0, 234.0)
	room.add_child(bot)
	await ctx.physics_frames(10)
	var gigi_health: int = gigi.get_health().health
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(15)
	ctx.check(bot.get_health().health == bot.get_health().max_health - 1, "The dash should hit the bot (health %d)" % bot.get_health().health)
	ctx.check(gigi.get_health().health == gigi_health, "Dashing into it should not hurt her")
