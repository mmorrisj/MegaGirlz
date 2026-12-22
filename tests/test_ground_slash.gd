extends RefCounted
## The ground slash: it hits soon after the button, she stands her ground
## while swinging, and a jump or dash gets her out of it.

const SWORD: String = "SquashPivot/Visual/SwordHitbox"


func _gigi_on_floor(ctx: TestContext) -> Sister:
	var gigi: Sister = ctx.load_room().get_node("Gigi")
	await ctx.physics_frames(30)
	return gigi


func test_hits_fast_and_only_while_the_blade_sweeps(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi_on_floor(ctx)
	var hitbox: Area2D = gigi.get_node(SWORD)
	ctx.press_key(KEY_J)
	var first_live: int = -1
	var length: int = 0
	for tick in range(1, 60):
		await ctx.physics_frames(1)
		if hitbox.monitoring:
			if first_live < 0:
				first_live = tick
		if tick > 2 and not gigi.is_attacking():
			length = tick
			break
	ctx.release_key(KEY_J)
	ctx.check(first_live > 2 and first_live <= 8, "The slash should be able to hit within 8 ticks, after a short wind-up (took %d)" % first_live)
	ctx.check(length > 0 and length <= 30, "The whole slash should take at most half a second (%d ticks)" % length)


## The hit window must match the art: compares the frame timings with the
## times the sword is live, for every sister's sheet.
func test_hit_window_matches_the_sweep_frames(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi_on_floor(ctx)
	for path in ["sister_base/sister", "gigi/gigi", "evie/evie", "lucy/lucy"]:
		var frames: SpriteFrames = load("res://assets/characters/%s_frames.tres" % path)
		var fps: float = frames.get_animation_speed(&"attack")
		var starts: Array[float] = [0.0]
		for i in frames.get_frame_count(&"attack"):
			starts.append(starts[i] + frames.get_frame_duration(&"attack", i) / fps)
		# Frames 4 and 5 (from 0) show the sword sweeping across.
		ctx.check(absf(gigi.attack_active_start - starts[4]) <= 0.03, "%s: the hit should start with the sweep (%.2f vs %.2f s)" % [path, gigi.attack_active_start, starts[4]])
		ctx.check(absf(gigi.attack_active_end - starts[6]) <= 0.03, "%s: the hit should end with the sweep (%.2f vs %.2f s)" % [path, gigi.attack_active_end, starts[6]])
		ctx.check(absf(gigi.attack_duration - starts[8]) <= 0.03, "%s: the slash should last as long as its art (%.2f vs %.2f s)" % [path, gigi.attack_duration, starts[8]])


func test_running_slash_stands_its_ground(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi_on_floor(ctx)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(5)
	ctx.press_key(KEY_J)
	await ctx.physics_frames(2)
	ctx.check(gigi.is_attacking(), "She should slash on the run")
	var x: float = gigi.global_position.x
	await ctx.physics_frames(10)
	ctx.check(gigi.is_attacking() and absf(gigi.global_position.x - x) < 1.0, "She should not slide while slashing (moved %.0f)" % (gigi.global_position.x - x))
	ctx.release_key(KEY_D)
	ctx.press_key(KEY_A)
	await ctx.physics_frames(3)
	ctx.check(gigi.is_attacking() and gigi.facing == 1, "She should not turn around mid-slash")
	ctx.release_key(KEY_A)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(25)
	ctx.check(not gigi.is_attacking() and gigi.global_position.x > x + 5.0, "She should run on once the slash ends")
	ctx.release_key(KEY_D)
	ctx.release_key(KEY_J)


func test_jump_and_dash_cancel_the_slash(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi_on_floor(ctx)
	for key: Key in [KEY_SPACE, KEY_L]:
		ctx.press_key(KEY_J)
		await ctx.physics_frames(4)
		ctx.release_key(KEY_J)
		ctx.check(gigi.is_attacking(), "She should be slashing")
		ctx.press_key(key)
		await ctx.physics_frames(4)
		var what: String = OS.get_keycode_string(key)
		ctx.check(not gigi.is_attacking() and not gigi.get_node(SWORD).monitoring, "%s should cancel the slash" % what)
		ctx.check(gigi.get_sprite().animation != &"attack", "%s should show its own pose, not the slash" % what)
		ctx.release_key(key)
		await ctx.physics_frames(60)


func test_no_ground_slash_during_a_dash(ctx: TestContext) -> void:
	var gigi: Sister = await _gigi_on_floor(ctx)
	ctx.press_key(KEY_L)
	await ctx.physics_frames(3)
	ctx.press_key(KEY_J)
	await ctx.physics_frames(3)
	ctx.check((gigi.get_node("Dash") as DashAbility).is_dashing() and not gigi.is_attacking(), "Attack mid-dash should not start a sliding slash")
	ctx.release_key(KEY_L)
	ctx.release_key(KEY_J)
