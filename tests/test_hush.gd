extends RefCounted
## The last boss's attacks: each is announced, hurts, and can be avoided.

const State := Hush.State
const Style := Hush.Style


func test_every_attack_is_announced(ctx: TestContext) -> void:
	var level: Node = await HushFight.enter(ctx, 0, 4400)
	var hush: Hush = HushFight.boss(level)
	var poses: Array[StringName] = []
	for angry in [false, true]:
		if angry:
			hush.get_health().take_damage(14)
		for style: Hush.Style in [Style.GIGI, Style.EVIE, Style.LUCY]:
			HushFight.warn(hush, style)
			poses.append((hush.get_node("Visual") as HushVisual).pose)
			var outline: Color = (hush.get_node("Visual") as HushVisual).get_outline_color()
			ctx.check(outline.is_equal_approx(Hush.COLORS[style]), "Her outline should take the style's color")
			var marked: Node2D = hush.get_node("Marker")
			ctx.check(marked.visible == (style == Style.LUCY), "Only Lucy's style marks the floor")
			ctx.check(hush.get_node("Visual/AimLines").visible == (style == Style.EVIE), "Only Evie's style shows lines")
			var frames: int = 0
			while hush.state in [State.WARN, State.LEAP] and frames < 200:
				ctx.check(not hush.get_node("ContactHitbox").monitoring, "A warning should be harmless")
				await ctx.physics_frames(1)
				frames += 1
			var least: int = 29 if angry else 41
			ctx.check(frames >= least and frames < least + 6, "It should last as long as promised (%d frames)" % frames)
			ctx.check(await HushFight.until(ctx, hush, State.REST), "and lead to an attack, then an opening")
	ctx.check(poses[0] != poses[1] and poses[1] != poses[2] and poses[0] != poses[2], "Each style should have its own pose")


func test_her_attacks_hurt_a_sister_who_does_nothing(ctx: TestContext) -> void:
	for style: Hush.Style in [Style.GIGI, Style.EVIE, Style.LUCY]:
		var level: Node = await HushFight.enter(ctx, 0, 4460, true)
		HushFight.warn(HushFight.boss(level), style)
		await ctx.physics_frames(140)
		ctx.check(HushFight.lost(HushFight.who(level).get_health()) == 1, "Style %d should cost her 1 health (%d)" % [style, HushFight.lost(HushFight.who(level).get_health())])


func test_gigis_dash_can_be_jumped(ctx: TestContext) -> void:
	for x: float in [4330.0, 4480.0]:
		var level: Node = await HushFight.enter(ctx, 2, x, true)
		var hush: Hush = HushFight.boss(level)
		HushFight.warn(hush, Style.GIGI)
		await HushFight.until(ctx, hush, State.DASH)
		while hush.state == State.DASH and hush.global_position.x - x > 75.0:
			await ctx.physics_frames(1)
		await ctx.tap_key(KEY_SPACE, 24)
		await HushFight.until(ctx, hush, State.REST)
		ctx.check(HushFight.lost(HushFight.who(level).get_health()) == 0, "A jump should clear the dash (from %.0f)" % x)
		ctx.check(hush.global_position.x < 4320.0, "She should skid at the far side (%.0f)" % hush.global_position.x)


func test_the_gap_between_the_stars_is_safe(ctx: TestContext) -> void:
	for x: float in [4400.0, 4520.0]:
		var level: Node = await HushFight.enter(ctx, 1, x, true)
		var hush: Hush = HushFight.boss(level)
		HushFight.warn(hush, Style.EVIE)
		await HushFight.until(ctx, hush, State.THROW)
		var stars: Array[Node] = level.get_children().filter(func(node: Node) -> bool: return node is Projectile)
		ctx.check(stars.size() == 3, "She should throw three stars (%d)" % stars.size())
		while is_instance_valid(stars[0]) and stars[0].global_position.x - x > 46.0:
			await ctx.physics_frames(1)
		await ctx.tap_key(KEY_SPACE, 24)
		await ctx.physics_frames(60)
		ctx.check(HushFight.lost(HushFight.who(level).get_health()) == 0, "Between the lines she should be safe (from %.0f)" % x)


func test_the_smash_can_be_walked_away_from(ctx: TestContext) -> void:
	for angry in [false, true]:
		var level: Node = await HushFight.enter(ctx, 0, 4500, true)
		var hush: Hush = HushFight.boss(level)
		if angry:
			hush.get_health().take_damage(14)
		HushFight.warn(hush, Style.LUCY)
		var mark: float = hush.get_node("Marker").global_position.x
		ctx.check(absf(mark - 4500.0) < 8.0, "The marker should be where she stood (%.0f)" % mark)
		await ctx.physics_frames(12)  # Time to see it.
		ctx.press_key(KEY_A)
		await HushFight.until(ctx, hush, State.REST)
		ctx.release_key(KEY_A)
		await ctx.physics_frames(60)
		ctx.check(absf(hush.global_position.x - mark) < 4.0, "She should land on the mark")
		ctx.check(HushFight.lost(HushFight.who(level).get_health()) == 0, "Walking away in time should be enough")


func test_the_short_wave_can_be_jumped(ctx: TestContext) -> void:
	var level: Node = await HushFight.enter(ctx, 0, 4500, true)
	var hush: Hush = HushFight.boss(level)
	HushFight.warn(hush, Style.LUCY)
	await ctx.physics_frames(5)
	HushFight.who(level).global_position.x = 4450.0
	await HushFight.until(ctx, hush, State.PLUNGE)
	await ctx.physics_frames(4)
	await ctx.tap_key(KEY_SPACE, 24)
	await ctx.physics_frames(60)
	ctx.check(HushFight.lost(HushFight.who(level).get_health()) == 0, "A jump should clear the wave")
	ctx.check(level.get_children().filter(func(node: Node) -> bool: return node is LightWave).is_empty(), "The wave should be short")


func test_no_style_comes_twice_in_a_row(ctx: TestContext) -> void:
	var level: Node = await HushFight.enter(ctx, 0, 4400)
	var hush: Hush = HushFight.boss(level)
	var seen: Dictionary[Hush.Style, int] = {}
	hush.start_fight()
	for i in 60:
		var before: Hush.Style = hush.style
		hush._next_style()
		ctx.check(hush.style != before, "The next style should be another one")
		seen[hush.style] = seen.get(hush.style, 0) + 1
	ctx.check(seen.size() == 3 and seen.values().min() > 5, "All three should come up (%s)" % seen)
