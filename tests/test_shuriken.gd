extends RefCounted
## Evie throws shuriken instead of slashing.


func _stars(room: Node) -> Array[Projectile]:
	var stars: Array[Projectile] = []
	for child in room.get_children():
		if child is Projectile:
			stars.append(child)
	return stars


func _swap_to_evie(ctx: TestContext, room: Node) -> Sister:
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(15)
	return room.get_node("Evie")


func test_evie_throws_a_star_instead_of_slashing(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var evie: Sister = await _swap_to_evie(ctx, room)
	var sprite: AnimatedSprite2D = evie.get_node("SquashPivot/Visual/Sprite")
	var sword: Area2D = evie.get_node("SquashPivot/Visual/SwordHitbox")
	await ctx.tap_key(KEY_X)
	ctx.check(evie.attack_kind == Sister.AttackKind.THROW, "X should make Evie throw")
	ctx.check(sprite.animation == &"throw", "The throw animation should play, got %s" % sprite.animation)
	var stars := _stars(room)
	ctx.check(stars.size() == 1, "One star should be in flight, got %d" % stars.size())
	if stars.is_empty():
		return
	var star: Projectile = stars[0]
	var start_x: float = star.global_position.x
	var sword_live: bool = false
	for i in 10:
		await ctx.physics_frames(1)
		sword_live = sword_live or sword.monitoring
	ctx.check(is_instance_valid(star) and star.global_position.x > start_x + 30.0, "The star should fly forward")
	ctx.check(not sword_live, "Evie's sword hitbox should stay off")


func test_three_stars_at_most_and_they_break_on_walls(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var evie: Sister = await _swap_to_evie(ctx, room)
	var thrower: ShurikenThrower = evie.get_node("SquashPivot/Visual/ShurikenThrower")
	# Four quick throws (one per throw pose) land before the first star
	# reaches the crates about a second away; the fourth must be refused.
	for i in 4:
		await ctx.tap_key(KEY_X)
		await ctx.physics_frames(11)
	ctx.check(thrower.get_in_flight() == 3, "Only 3 stars may be in flight, got %d" % thrower.get_in_flight())
	# The crates on the right are well within the 2 s lifetime.
	await ctx.physics_frames(80)
	ctx.check(thrower.get_in_flight() == 0 and _stars(room).is_empty(), "Stars should break on the walls")


func test_evie_throws_in_the_air_too(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var evie: Sister = await _swap_to_evie(ctx, room)
	var arc: SlashArc = evie.get_node("SquashPivot/Visual/SlashArc")
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(6)
	await ctx.tap_key(KEY_X)
	ctx.release_key(KEY_SPACE)
	ctx.check(evie.attack_kind == Sister.AttackKind.THROW, "X in the air should still throw")
	ctx.check(not arc.visible, "Evie should not do the overhead sword slash")
	ctx.check(_stars(room).size() == 1, "A star should be thrown from the air")


func test_gigi_and_lucy_keep_their_swords(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	ctx.check((room.get_node("Gigi") as Sister).weapon == Sister.Weapon.SWORD, "Gigi should use the sword")
	ctx.check((room.get_node("Lucy") as Sister).weapon == Sister.Weapon.SWORD, "Lucy should use the sword")
	ctx.check((room.get_node("Evie") as Sister).weapon == Sister.Weapon.SHURIKEN, "Evie should use shuriken")
	await ctx.physics_frames(1)


## Throws with `held` keys down; checks the star's path and Evie's pose.
func _check_aimed_throw(ctx: TestContext, held: Array[Key], heading: Vector2, pose: StringName) -> void:
	var room: Node = ctx.load_room()
	var evie: Sister = await _swap_to_evie(ctx, room)
	for key: Key in held:
		ctx.press_key(key)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)
	ctx.check(evie.get_sprite().animation == pose, "She should show %s, got %s" % [pose, evie.get_sprite().animation])
	var stars := _stars(room)
	ctx.check(stars.size() == 1, "One star should be in flight, got %d" % stars.size())
	if stars.is_empty():
		return
	var start: Vector2 = stars[0].global_position
	ctx.check(start.y < evie.global_position.y - 15.0, "The star should leave her raised hand")
	# Short: the test room has a platform overhead for it to break on.
	await ctx.physics_frames(4)
	var path: Vector2 = stars[0].global_position - start
	ctx.check(absf(path.angle_to(heading)) < 0.01, "The star should fly along %s, went %s" % [heading, path])
	ctx.check(absf(path.length() - stars[0].speed * 4.0 / 60.0) < 1.0, "At the usual speed (went %.1f px)" % path.length())


func test_up_throws_straight_up(ctx: TestContext) -> void:
	await _check_aimed_throw(ctx, [KEY_W], Vector2.UP, &"throw_up")


func test_up_and_right_throws_diagonally(ctx: TestContext) -> void:
	await _check_aimed_throw(ctx, [KEY_W, KEY_D], Vector2(1, -1), &"throw_diagonal")


func test_up_and_left_throws_diagonally_left(ctx: TestContext) -> void:
	await _check_aimed_throw(ctx, [KEY_W, KEY_A], Vector2(-1, -1), &"throw_diagonal")


func test_angled_throws_work_in_the_air(ctx: TestContext) -> void:
	await _check_aimed_throw(ctx, [KEY_SPACE, KEY_W], Vector2.UP, &"throw_up")


func test_angled_throws_share_the_limit_of_three(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var evie: Sister = await _swap_to_evie(ctx, room)
	var thrower: ShurikenThrower = evie.get_node("SquashPivot/Visual/ShurikenThrower")
	thrower.max_in_flight = 1
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(12)
	ctx.press_key(KEY_W)
	await ctx.tap_key(KEY_J)
	ctx.check(_stars(room).size() == 1, "An angled star should count toward the limit, got %d" % _stars(room).size())


func test_she_twirls_on_after_the_star_has_left(ctx: TestContext) -> void:
	for upward in [false, true]:
		var room: Node = ctx.load_room()
		var evie: Sister = await _swap_to_evie(ctx, room)
		if upward:
			ctx.press_key(KEY_W)
		await ctx.tap_key(KEY_X)
		ctx.check(_stars(room).size() == 1, "The star should leave at once")
		var pose: StringName = &"throw_up" if upward else &"throw"
		var last_frame: int = 0
		var pose_ticks: int = 0
		var attack_ticks: int = 0
		for i in 40:
			await ctx.physics_frames(1)
			if evie.is_attacking():
				attack_ticks += 1
			if evie.get_sprite().animation == pose:
				pose_ticks += 1
				last_frame = maxi(last_frame, evie.get_sprite().frame)
		if upward:
			ctx.release_key(KEY_W)
		ctx.check(attack_ticks <= 13, "She should be free to throw again as soon as before (%d ticks)" % attack_ticks)
		ctx.check(last_frame == 4 and pose_ticks > 15 and pose_ticks < 25, "%s should play to its end in a third of a second (frame %d, %d ticks)" % [pose, last_frame, pose_ticks])
		ctx.check(evie.get_sprite().animation == &"idle", "and she should stand again after it")


func test_whatever_she_does_next_cuts_the_twirl_short(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var evie: Sister = await _swap_to_evie(ctx, room)
	var sprite: AnimatedSprite2D = evie.get_sprite()
	await ctx.tap_key(KEY_X)
	await ctx.physics_frames(12)
	ctx.check(sprite.animation == &"throw" and sprite.frame >= 3, "She should be turning (frame %d)" % sprite.frame)
	await ctx.tap_key(KEY_X)
	ctx.check(_stars(room).size() == 2 and sprite.frame == 0, "Another throw should start over at once")
	await ctx.physics_frames(12)
	ctx.press_key(KEY_A)
	await ctx.physics_frames(2)
	ctx.check(sprite.animation == &"run", "Running should end it, or she would slide along on one toe (%s)" % sprite.animation)
	ctx.release_key(KEY_A)
	await ctx.physics_frames(30)
	await ctx.tap_key(KEY_X)
	await ctx.physics_frames(12)
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(20)
	await ctx.tap_key(KEY_Q)
	await ctx.physics_frames(2)
	ctx.check((room.get_node("Party") as Party).get_active() == evie and sprite.animation == &"idle", "Swapped back in she should not finish an old spin (%s)" % sprite.animation)


func test_everything_drawn_over_her_follows_the_twirl(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var evie: Sister = await _swap_to_evie(ctx, room)
	var overlays: Array[SpriteFrames] = [
		load("res://assets/characters/gadgets/cannon_arm/steel_frames.tres"),
		load("res://assets/characters/gadgets/cannon_arm/glow_frames.tres"),
		evie.hairstyle_frames,
		(evie.get_node("SquashPivot/Visual/RobotGlow") as AnimatedSprite2D).sprite_frames,
	]
	var body: SpriteFrames = evie.get_sprite().sprite_frames
	for pose: StringName in [&"throw", &"throw_up", &"throw_diagonal"]:
		for frames in overlays:
			ctx.check(frames.get_frame_count(pose) == body.get_frame_count(pose), "%s should have as many frames in %s" % [pose, frames.resource_path])
			for i in body.get_frame_count(pose):
				ctx.check((frames.get_frame_texture(pose, i) as AtlasTexture).region == (body.get_frame_texture(pose, i) as AtlasTexture).region, "%s frame %d should show the same pose in %s" % [pose, i, frames.resource_path])
