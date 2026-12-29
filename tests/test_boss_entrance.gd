extends RefCounted
## The start of a boss fight and of a stage: the boss's health bar fills up
## before it wakes, and READY flashes when a stage opens.

const CLIFFS: String = "res://scenes/levels/magic_cliffs.tscn"
const HARBOR: String = "res://scenes/levels/sunset_harbor.tscn"


## A level with its fight just triggered: [level, arena, boss, health bar].
func _entrance(ctx: TestContext, path: String) -> Array:
	var level: Node = ctx.load_room(path)
	await ctx.physics_frames(5)
	var arena: BossArena = level.get_node("BossArena")
	arena._on_trigger_body_entered(arena.party.get_active())
	return [level, arena, arena.boss, arena.get_node("BossHealthBar")]


func test_the_bar_fills_before_the_boss_wakes(ctx: TestContext) -> void:
	for path: String in [CLIFFS, HARBOR]:
		var setup: Array = await _entrance(ctx, path)
		var boss: Boss = setup[2]
		var bar: BossHealthBar = setup[3]
		var most: int = boss.get_health().max_health
		var ticks: Array[int] = [0]
		bar.segment_filled.connect(func() -> void: ticks[0] += 1)
		ctx.check(bar.visible and bar.get_shown_health() == 0, "%s: the bar should start empty" % boss.name)
		await ctx.physics_frames(int(bar.fill_time * 30.0))
		var half: int = bar.get_shown_health()
		ctx.check(half > 0 and half < most, "%s: it should be part full halfway (%d of %d)" % [boss.name, half, most])
		ctx.check(boss.is_dormant(), "%s should sleep until the bar is full" % boss.name)
		await ctx.physics_frames(int(bar.fill_time * 30.0) + 4)
		ctx.check(bar.get_shown_health() == most and ticks[0] == most, "%s: it should fill one segment at a time (%d ticks)" % [boss.name, ticks[0]])
		ctx.check(not boss.is_dormant(), "%s should wake when the bar is full" % boss.name)
		boss.get_health().take_damage(1)
		ctx.check(bar.get_shown_health() == most - 1, "%s: then the bar should follow its health" % boss.name)


func test_a_wipe_during_the_entrance_leaves_the_boss_asleep(ctx: TestContext) -> void:
	var setup: Array = await _entrance(ctx, CLIFFS)
	var arena: BossArena = setup[1]
	var boss: Boss = setup[2]
	var bar: BossHealthBar = setup[3]
	await ctx.physics_frames(10)
	arena.party.respawn_team()
	await ctx.physics_frames(int(bar.fill_time * 60.0) + 10)
	ctx.check(boss.is_dormant() and not bar.visible, "The entrance should stop with the fight")
	arena._on_trigger_body_entered(arena.party.get_active())
	ctx.check(bar.visible and bar.get_shown_health() == 0, "The next attempt should fill it from empty again")


func test_pausing_holds_the_entrance(ctx: TestContext) -> void:
	var setup: Array = await _entrance(ctx, CLIFFS)
	var bar: BossHealthBar = setup[3]
	await ctx.physics_frames(15)
	var shown: int = bar.get_shown_health()
	ctx.tree.paused = true
	await ctx.physics_frames(30)
	ctx.check(bar.get_shown_health() == shown, "The bar should wait while the game is paused")
	ctx.tree.paused = false


func test_ready_flashes_as_a_stage_starts(ctx: TestContext) -> void:
	for path: String in [CLIFFS, HARBOR]:
		var level: Node = ctx.load_room(path)
		var banner: ReadyBanner = level.get_node("ReadyBanner")
		ctx.check((banner.get_node("Label") as PixelLabel).text == "READY", "It should say READY")
		var flashes: int = 0
		var was_visible: bool = false
		var last_seen: int = 0
		var length: int = int(banner.flash_count * (banner.on_time + banner.off_time) * 60.0)
		for i in length + 10:
			await ctx.physics_frames(1)
			var seen: bool = is_instance_valid(banner) and (banner.get_node("Label") as PixelLabel).visible
			if seen and not was_visible:
				flashes += 1
			if seen:
				last_seen = i
			was_visible = seen
		ctx.check(flashes == 4, "%s: READY should flash 4 times (saw %d)" % [level.name, flashes])
		ctx.check(last_seen < 100, "%s: it should be gone in under two seconds" % level.name)
		ctx.check(not is_instance_valid(banner), "%s: and then remove itself" % level.name)
