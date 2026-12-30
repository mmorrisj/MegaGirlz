extends RefCounted
## When the last boss can be hit, and by whom it hurts most.

const State := Hush.State
const Style := Hush.Style


func _hit(hush: Hush, attack: StringName) -> int:
	var before: int = hush.get_health().health
	hush._hurtbox._invulnerable_left = 0.0
	hush._hurtbox.receive_hit(1, Vector2.ZERO, attack)
	return before - hush.get_health().health


func test_each_style_is_weak_to_the_next_sister(ctx: TestContext) -> void:
	var level: Node = await HushFight.enter(ctx, 0, 4300)
	var hush: Hush = HushFight.boss(level)
	var weak: Dictionary[Hush.Style, StringName] = {Style.GIGI: &"shuriken", Style.EVIE: &"smash", Style.LUCY: &"dash"}
	var times: Dictionary[Hush.Style, int] = {Style.GIGI: 2, Style.EVIE: 3, Style.LUCY: 3}
	for style: Hush.Style in weak:
		HushFight.warn(hush, style)
		if style != Style.LUCY:
			ctx.check(_hit(hush, weak[style]) == 1, "Before the opening it should do its normal damage")
		await HushFight.until(ctx, hush, State.REST)
		for attack: StringName in [&"shuriken", &"smash", &"dash", &"sword", &"air_slash", &"rising_slash"]:
			var expected: int = times[style] if attack == weak[style] else 1
			ctx.check(_hit(hush, attack) == expected, "%s in style %d's opening should do %d" % [attack, style, expected])
		hush.get_health().restore()


func test_she_cannot_be_hit_in_the_middle_of_an_attack(ctx: TestContext) -> void:
	var level: Node = await HushFight.enter(ctx, 0, 4400)
	var hush: Hush = HushFight.boss(level)
	ctx.check(_hit(hush, &"sword") == 0, "Not before the fight")
	for pair: Array in [[Style.GIGI, State.DASH], [Style.EVIE, State.THROW], [Style.LUCY, State.LEAP], [Style.LUCY, State.PLUNGE]]:
		HushFight.warn(hush, pair[0])
		await HushFight.until(ctx, hush, pair[1])
		ctx.check(_hit(hush, &"sword") == 0, "Not during state %d" % pair[1])


## With real buttons, standing where a player would be after dodging.
func test_the_next_sister_can_answer_in_time(ctx: TestContext) -> void:
	# Gigi's style, Evie's stars.
	var level: Node = await HushFight.enter(ctx, 0, 4500)
	var hush: Hush = HushFight.boss(level)
	HushFight.warn(hush, Style.GIGI)
	await HushFight.until(ctx, hush, State.REST)
	await ctx.tap_key(KEY_E)
	await ctx.tap_key(KEY_A, 3)
	for i in 3:
		await ctx.tap_key(KEY_J)
		await ctx.physics_frames(16)
	await ctx.physics_frames(30)
	ctx.check(HushFight.lost(hush.get_health()) >= 4, "Evie's stars should reach her in time (%d)" % HushFight.lost(hush.get_health()))
	# Evie's style, Lucy's smash.
	level = await HushFight.enter(ctx, 1, 4540)
	hush = HushFight.boss(level)
	HushFight.warn(hush, Style.EVIE)
	await HushFight.until(ctx, hush, State.REST)
	await ctx.physics_frames(22)  # Her level star flies past first.
	await ctx.tap_key(KEY_E)
	ctx.press_key(KEY_D)
	await ctx.tap_key(KEY_SPACE, 12)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_SPACE, 10)
	await ctx.physics_frames(4)
	ctx.release_key(KEY_D)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(30)
	ctx.check(HushFight.lost(hush.get_health()) >= 6, "Lucy's smash should land in time (%d)" % HushFight.lost(hush.get_health()))
	# Lucy's style, Gigi's dash.
	level = await HushFight.enter(ctx, 2, 4500)
	hush = HushFight.boss(level)
	HushFight.warn(hush, Style.LUCY)
	await ctx.physics_frames(10)
	ctx.press_key(KEY_A)
	await HushFight.until(ctx, hush, State.REST)
	ctx.release_key(KEY_A)
	await ctx.physics_frames(26)  # The short wave runs out first.
	await ctx.tap_key(KEY_E)
	await ctx.tap_key(KEY_D, 20)
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(30)
	ctx.check(HushFight.lost(hush.get_health()) >= 3, "Gigi's dash should reach her in time (%d)" % HushFight.lost(hush.get_health()))


func test_half_health_cracks_the_mask_and_links_two_styles(ctx: TestContext) -> void:
	var level: Node = await HushFight.enter(ctx, 0, 4300)
	var hush: Hush = HushFight.boss(level)
	var visual: HushVisual = hush.get_node("Visual")
	var count: Array[int] = [0]
	hush.warned.connect(func() -> void: count[0] += 1)
	hush.start_fight()
	await HushFight.until(ctx, hush, State.REST)
	ctx.check(count[0] == 1 and not visual.is_cracked(), "One style, then a rest (%d)" % count[0])
	hush.get_health().take_damage(13)
	_hit(hush, &"sword")
	await ctx.physics_frames(2)
	ctx.check(visual.is_cracked(), "The mask should crack at half health")
	count[0] = 0
	hush._state_left = 0.0
	await ctx.physics_frames(2)
	await HushFight.until(ctx, hush, State.REST)
	ctx.check(count[0] == 2, "Then two styles before she rests (%d)" % count[0])
