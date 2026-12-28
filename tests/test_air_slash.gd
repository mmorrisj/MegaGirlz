extends RefCounted
## Overhead slash: attacking in the air instead of on the ground.


func test_attack_in_the_air_is_an_overhead_slash(ctx: TestContext) -> void:
	var gigi: Sister = ctx.load_room().get_node("Gigi")
	var sprite: AnimatedSprite2D = gigi.get_node("SquashPivot/Visual/Sprite")
	var air_hitbox: Area2D = gigi.get_node("SquashPivot/Visual/AirSlashHitbox")
	var ground_hitbox: Area2D = gigi.get_node("SquashPivot/Visual/SwordHitbox")
	var arc: SlashArc = gigi.get_node("SquashPivot/Visual/SlashArc")
	await ctx.physics_frames(30)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(6)
	await ctx.tap_key(KEY_X)
	ctx.check(gigi.is_attacking() and gigi.attack_kind == Sister.AttackKind.AIR, "X in the air should start an air slash")
	ctx.check(sprite.animation == &"air_slash", "The air slash animation should play, got %s" % sprite.animation)
	ctx.check(arc.visible, "The slash arc should appear")
	var air_live: bool = false
	var ground_live: bool = false
	for i in 25:
		await ctx.physics_frames(1)
		air_live = air_live or air_hitbox.monitoring
		ground_live = ground_live or ground_hitbox.monitoring
	ctx.release_key(KEY_SPACE)
	ctx.check(air_live, "The overhead hitbox should hit during the sweep")
	ctx.check(not ground_live, "The ground slash hitbox should stay off")
	ctx.check(not gigi.is_attacking() and not air_hitbox.monitoring, "The air slash should end on its own")


func test_ground_attack_is_still_the_ground_slash(ctx: TestContext) -> void:
	var gigi: Sister = ctx.load_room().get_node("Gigi")
	var sprite: AnimatedSprite2D = gigi.get_node("SquashPivot/Visual/Sprite")
	var air_hitbox: Area2D = gigi.get_node("SquashPivot/Visual/AirSlashHitbox")
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_X)
	ctx.check(gigi.attack_kind == Sister.AttackKind.GROUND, "X on the ground should be the ground slash")
	ctx.check(sprite.animation == &"attack", "The ground slash animation should play, got %s" % sprite.animation)
	var air_live: bool = false
	for i in 40:
		await ctx.physics_frames(1)
		air_live = air_live or air_hitbox.monitoring
	ctx.check(not air_live, "The overhead hitbox should stay off on the ground")


func test_landing_cuts_the_air_slash_short(ctx: TestContext) -> void:
	var gigi: Sister = ctx.load_room().get_node("Gigi")
	var arc: SlashArc = gigi.get_node("SquashPivot/Visual/SlashArc")
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_SPACE, 3)
	# A tapped jump is short: wait until she is falling fast, so she lands
	# before the slash would finish on its own.
	for i in 30:
		await ctx.physics_frames(1)
		if gigi.velocity.y > 150.0:
			break
	await ctx.tap_key(KEY_X)
	ctx.check(gigi.is_attacking() and gigi.attack_kind == Sister.AttackKind.AIR, "Should start an air slash just before landing")
	for i in 15:
		await ctx.physics_frames(1)
		if gigi.is_on_floor():
			break
	await ctx.physics_frames(2)
	ctx.check(gigi.is_on_floor(), "She should have landed")
	ctx.check(not gigi.is_attacking(), "Landing should end the air slash")
	ctx.check(not arc.visible, "Landing should clear the slash arc")


## The tip of the blade in one frame, from the arc's center: the farthest lit
## pixel of the slash glow, which holds only the blade.
func _blade_tip(frames: SpriteFrames, frame: int, center: Vector2) -> Vector2:
	var image: Image = frames.get_frame_texture(&"air_slash", frame).get_image()
	var tip := Vector2.ZERO
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				var at: Vector2 = Vector2(x + 0.5, y + 0.5) - image.get_size() / 2.0 - center
				if at.length() > tip.length():
					tip = at
	return tip


func test_the_blade_follows_the_arc(ctx: TestContext) -> void:
	var gigi: Sister = ctx.load_room().get_node("Gigi")
	var visual: Node2D = gigi.get_node("SquashPivot/Visual")
	var glow: AnimatedSprite2D = visual.get_node("SlashGlow")
	var arc: SlashArc = visual.get_node("SlashArc")
	var shape: CollisionShape2D = visual.get_node("AirSlashHitbox/CollisionShape2D")
	var hit_area: Rect2 = shape.shape.get_rect()
	hit_area.position += shape.position
	var frames: SpriteFrames = glow.sprite_frames
	var time: float = 0.0
	for i in frames.get_frame_count(&"air_slash"):
		var seconds: float = frames.get_frame_duration(&"air_slash", i) / frames.get_animation_speed(&"air_slash")
		var tip: Vector2 = _blade_tip(frames, i, arc.position - glow.position)
		var arc_angle: float = arc.get_blade_angle(time + seconds / 2.0)
		var off: float = absf(angle_difference(tip.angle(), deg_to_rad(arc_angle)))
		ctx.check(rad_to_deg(off) < 25.0, "Frame %d: the blade points to %.0f degrees, the arc to %.0f" % [i, rad_to_deg(tip.angle()), arc_angle])
		ctx.check(absf(tip.length() - arc.radius) < 3.0, "Frame %d: the blade should reach the arc's edge (%.0f of %.0f px)" % [i, tip.length(), arc.radius])
		if time >= arc.delay:
			ctx.check(hit_area.grow(6.0).has_point(arc.position + tip), "Frame %d: what the blade touches should be hit" % i)
		time += seconds
	ctx.check(absf(time - gigi.air_attack_duration) < 0.02, "The frames should last as long as the slash (%.2f s)" % time)
