extends RefCounted
## Gigi's rising slash: hold up and attack on the ground to leap, blade first.

const PATROL_BOT_SCENE: PackedScene = preload("res://scenes/enemies/patrol_bot.tscn")


func _gigi(ctx: TestContext) -> Sister:
	var room: Node = ctx.load_room()
	await ctx.physics_frames(30)
	return room.get_node("Gigi")


## Holds up and taps attack.
func _rise(ctx: TestContext) -> void:
	ctx.press_key(KEY_W)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)


func test_up_attack_on_the_ground_rises(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	var rising: RisingSlashAbility = gigi.get_node("RisingSlash")
	var sprite: AnimatedSprite2D = gigi.get_sprite()
	var start_y: float = gigi.global_position.y
	await _rise(ctx)
	await ctx.physics_frames(1)
	ctx.check(rising.is_rising(), "Up + attack should start the rising slash")
	ctx.check(not gigi.is_attacking(), "It should replace the ground slash")
	ctx.check(sprite.animation == &"rising_slash", "The rising pose should show, got %s" % sprite.animation)
	ctx.check(rising.get_rising_hitbox().monitoring, "The blade should be live on the way up")
	ctx.check(gigi.get_node("SquashPivot/Visual/RisingSlashArc").visible, "The trail should show")
	var top: float = start_y
	for i in 40:
		await ctx.physics_frames(1)
		top = minf(top, gigi.global_position.y)
	ctx.check(absf((start_y - top) - gigi.jump_height) < 8.0, "She should rise about a full jump (%.0f px)" % (start_y - top))
	ctx.check(not rising.is_rising(), "The slash should end at the top")
	ctx.check(not rising.get_rising_hitbox().monitoring, "The blade should be off on the way down")


func test_attack_without_up_is_the_ground_slash(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	await ctx.tap_key(KEY_J)
	ctx.check(gigi.is_attacking() and gigi.attack_kind == Sister.AttackKind.GROUND, "Plain attack should stay the ground slash")
	ctx.check(gigi.is_on_floor(), "She should stay on the ground")


func test_up_attack_in_the_air_is_the_air_slash(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	var rising: RisingSlashAbility = gigi.get_node("RisingSlash")
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(8)
	await _rise(ctx)
	ctx.check(not rising.is_rising(), "It should not work in mid-air")
	ctx.check(gigi.is_attacking() and gigi.attack_kind == Sister.AttackKind.AIR, "It should be the overhead slash")


func test_attacking_again_while_rising_does_nothing(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	await _rise(ctx)
	await ctx.physics_frames(4)
	await ctx.tap_key(KEY_J)
	ctx.check((gigi.get_node("RisingSlash") as RisingSlashAbility).is_rising(), "She should still be rising")
	ctx.check(not gigi.is_attacking(), "No overhead slash on top of it")


func test_hits_an_enemy_above_for_two_without_hurting_her(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	var bot: PatrolBot = PATROL_BOT_SCENE.instantiate()
	bot.position = gigi.global_position + Vector2(8, -50)
	gigi.get_parent().add_child(bot)
	bot.set_physics_process(false)  # Hangs in the air above her.
	await _rise(ctx)
	var was_hurt: bool = false
	for i in 40:  # Up, and back down past the bot, which survives.
		await ctx.physics_frames(1)
		was_hurt = was_hurt or gigi.is_stunned()
	var health: HealthComponent = bot.get_health()
	ctx.check(health.health == health.max_health - 2, "The rise should deal exactly 2 damage (health %d of %d)" % [health.health, health.max_health])
	ctx.check(not was_hurt, "Hitting an enemy that survives should not get her hurt")


func test_missing_leaves_her_open_on_the_way_down(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	await _rise(ctx)
	while (gigi.get_node("RisingSlash") as RisingSlashAbility).is_rising():
		await ctx.physics_frames(1)
	await ctx.physics_frames(2)
	gigi.get_hurtbox().receive_hit(1, gigi.global_position + Vector2(10, 0), &"")
	ctx.check(gigi.is_stunned(), "After a miss she should be open to hits on the way down")


func test_dash_takes_over_from_the_rise(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	var rising: RisingSlashAbility = gigi.get_node("RisingSlash")
	await _rise(ctx)
	await ctx.physics_frames(6)
	await ctx.tap_key(KEY_L)
	ctx.check((gigi.get_node("Dash") as DashAbility).is_dashing(), "She should be able to dash out of the rise")
	ctx.check(not rising.is_rising(), "The dash should end the rise")


func test_rise_cancels_a_dash(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	ctx.press_key(KEY_W)
	await ctx.tap_key(KEY_L)
	await ctx.tap_key(KEY_J)
	ctx.check((gigi.get_node("RisingSlash") as RisingSlashAbility).is_rising(), "She should be able to rise out of a dash")
	ctx.check(not (gigi.get_node("Dash") as DashAbility).is_dashing(), "The rise should end the dash")


func test_swapping_out_ends_the_rise(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	var rising: RisingSlashAbility = gigi.get_node("RisingSlash")
	await _rise(ctx)
	await ctx.physics_frames(3)
	ctx.check(rising.is_invulnerable(), "She should be safe on the way up")
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(2)
	ctx.check(not rising.is_rising(), "Swapping out should end the rise")
	ctx.check(not rising.get_rising_hitbox().monitoring, "And switch the blade off")


func test_only_gigi_has_it(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	for sister_name: String in ["Evie", "Lucy"]:
		ctx.check(room.get_node_or_null(sister_name + "/RisingSlash") == null, "%s should not have the rising slash" % sister_name)


func test_the_arc_follows_the_blade_and_stays_in_reach(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi(ctx)
	var visual: Node2D = gigi.get_node("SquashPivot/Visual")
	var glow: AnimatedSprite2D = visual.get_node("SlashGlow")
	var arc: SlashArc = visual.get_node("RisingSlashArc")
	var hit_area: Rect2 = BladeProbe.get_hit_area((gigi.get_node("RisingSlash") as RisingSlashAbility).get_rising_hitbox())
	# The first frame is on screen during the sweep, the second from then on.
	var first_frame: float = 1.0 / glow.sprite_frames.get_animation_speed(&"rising_slash")
	var angles: Array[float] = [arc.get_blade_angle(first_frame / 2.0), arc.end_angle]
	for i in 2:
		var tip: Vector2 = BladeProbe.get_tip(glow, &"rising_slash", i, arc)
		var off: float = rad_to_deg(absf(angle_difference(tip.angle(), deg_to_rad(angles[i]))))
		ctx.check(off < 25.0, "Frame %d: the blade points to %.0f degrees, the arc to %.0f" % [i, rad_to_deg(tip.angle()), angles[i]])
		ctx.check(absf(tip.length() - arc.radius) < 3.0, "Frame %d: the blade should reach the arc's edge (%.0f of %.0f px)" % [i, tip.length(), arc.radius])
	# An enemy the trail passes through must be hit.
	var worst: float = 0.0
	for i in 21:
		var edge: Vector2 = arc.position + Vector2.from_angle(deg_to_rad(lerpf(arc.start_angle, arc.end_angle, i / 20.0))) * arc.radius
		worst = maxf(worst, edge.distance_to(edge.clamp(hit_area.position, hit_area.end)))
	ctx.check(worst <= 6.5, "The arc should stay within a few pixels of the area that hits (it reaches %.0f px past it)" % worst)
