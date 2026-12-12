extends RefCounted
## The sisters' robot details: a glowing visor and chest core, drawn on an
## overlay that follows the sprite and glows in each sister's color.


func test_glow_frames_mirror_every_animation(ctx: TestContext) -> void:
	var base: SpriteFrames = load("res://assets/characters/sister_base/sister_frames.tres")
	var glow: SpriteFrames = load("res://assets/characters/sister_base/robot_glow_frames.tres")
	for animation in base.get_animation_names():
		ctx.check(glow.has_animation(animation) and glow.get_frame_count(animation) == base.get_frame_count(animation),
			"Robot glow frames should mirror the '%s' animation" % animation)


func test_each_sister_glows_in_her_own_color(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	await ctx.physics_frames(5)
	for sister_name in ["Gigi", "Evie", "Lucy"]:
		var sister: Sister = room.get_node(sister_name)
		var glow: AnimatedSprite2D = sister.get_node("SquashPivot/Visual/RobotGlow")
		var tint: Color = glow.self_modulate
		ctx.check(maxf(tint.r, maxf(tint.g, tint.b)) > 1.0, "%s's robot glow should be bright enough to bloom" % sister_name)
		# The brightest channel of the tint should match her signature color's.
		var sig: Color = sister.signature_color
		var sig_max: float = maxf(sig.r, maxf(sig.g, sig.b))
		var tint_max: float = maxf(tint.r, maxf(tint.g, tint.b))
		ctx.check((sig.r == sig_max) == (tint.r == tint_max) and (sig.b == sig_max) == (tint.b == tint_max),
			"%s's robot glow should take her signature color" % sister_name)


func test_glow_follows_the_sprite(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	var glow: AnimatedSprite2D = gigi.get_node("SquashPivot/Visual/RobotGlow")
	await ctx.physics_frames(10)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(10)
	ctx.check(glow.animation == gigi.get_sprite().animation and glow.frame == gigi.get_sprite().frame,
		"The glow should show the same animation and frame as Gigi (%s/%d vs %s/%d)" % [glow.animation, glow.frame, gigi.get_sprite().animation, gigi.get_sprite().frame])
	ctx.release_key(KEY_D)
