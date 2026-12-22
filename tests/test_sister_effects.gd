extends RefCounted
## Dust at a sister's feet when she lands, starts running or turns, and the
## flash and spark ring she leaves when she is knocked out.


## Colors of the particle bursts in the room, oldest first.
func _bursts(room: Node) -> Array[Color]:
	var colors: Array[Color] = []
	for child in room.get_children():
		if child is CPUParticles2D:
			colors.append(child.color)
	return colors


func _dust_count(room: Node) -> int:
	return _bursts(room).count(DustPuff.COLOR)


## Settled on the floor, with the dust of arriving gone.
func _settle(ctx: TestContext) -> void:
	await ctx.physics_frames(90)


func test_landing_dust_grows_with_the_fall(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var dust: MovementDust = room.get_node("Gigi/Dust")
	await _settle(ctx)
	dust.play_land(60.0)
	ctx.check(_dust_count(room) == 0, "Stepping off a small ledge should raise no dust")
	var amounts: Array[int] = []
	for fall_speed: float in [200.0, 420.0]:
		var before: int = _dust_count(room)
		dust.play_land(fall_speed)
		ctx.check(_dust_count(room) == before + 2, "A landing should puff to both sides")
		amounts.append((room.get_child(-1) as CPUParticles2D).amount)
	ctx.check(amounts[1] > amounts[0], "A harder landing should raise more dust (%s)" % [amounts])


func test_jumping_and_landing_raises_dust(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	await _settle(ctx)
	await ctx.tap_key(KEY_SPACE, 15)
	var seen: int = 0
	for i in 60:
		await ctx.physics_frames(1)
		seen = maxi(seen, _dust_count(room))
	ctx.check(seen == 2, "Landing a jump should raise two puffs (saw %d)" % seen)
	await _settle(ctx)
	ctx.check(_dust_count(room) == 0, "Finished dust should be freed")


func test_running_dust_only_on_starts_and_turns(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	await _settle(ctx)
	var puffs: Array[int] = [0]
	room.child_entered_tree.connect(func(node: Node) -> void:
		if node is CPUParticles2D:
			puffs[0] += 1)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(12)
	ctx.check(puffs[0] == 1, "Starting to run should kick up one puff, not one per tick (%d)" % puffs[0])
	ctx.release_key(KEY_D)
	ctx.press_key(KEY_A)
	await ctx.physics_frames(8)
	ctx.check(puffs[0] == 2, "Turning around should kick up another (%d)" % puffs[0])
	await ctx.tap_key(KEY_E)
	await ctx.physics_frames(3)
	ctx.check((room.get_node("Party") as Party).get_active().name == &"Evie", "Evie should have taken over")
	ctx.check(puffs[0] == 2, "Swapping on the run is not a fresh start (%d)" % puffs[0])
	ctx.release_key(KEY_A)


func test_knockout_leaves_a_flash_and_sparks_in_her_color(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await _settle(ctx)
	var at: Vector2 = gigi.global_position
	gigi.get_health().take_damage(gigi.get_health().max_health)
	ctx.check(HitStop.is_active(), "A knockout should freeze the game for a moment")
	ctx.check(room.get_children().any(func(n: Node) -> bool: return n is Afterimage), "She should flash")
	var ring: CPUParticles2D = null
	for child in room.get_children():
		if child is CPUParticles2D:
			ring = child
	ctx.check(ring != null and ring.global_position == at, "Sparks should burst from where she stood")
	if ring:
		var expected: Color = gigi.signature_color * 2.2
		ctx.check(is_equal_approx(ring.color.r, expected.r) and is_equal_approx(ring.color.b, expected.b), "The sparks should be in her color")
	await ctx.physics_frames(120)
	ctx.check(not HitStop.is_active() and _bursts(room).is_empty(), "The effects should end and clean up")


func test_last_knockout_is_seen_before_the_respawn(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var party: Party = room.get_node("Party")
	await _settle(ctx)
	party.get_active().global_position = Vector2(200, 220)
	await ctx.physics_frames(5)
	for i in party.members.size():
		party.get_active().get_health().take_damage(99)
	await ctx.physics_frames(10)
	var last: Sister = party.get_active()
	ctx.check(party.is_down(last) and not last.visible, "She should be gone, not respawned yet")
	ctx.check(absf(last.global_position.x - 200.0) < 5.0, "The camera should still be where she fell")
	for i in 150:
		await ctx.physics_frames(1)
		if not party.is_down(party.get_active()):
			break
	var active: Sister = party.get_active()
	ctx.check(active.visible and active.global_position.distance_to(party.respawn_point) < 10.0, "Then the team should respawn")
	ctx.press_key(KEY_D)
	var x: float = active.global_position.x
	await ctx.physics_frames(15)
	ctx.release_key(KEY_D)
	ctx.check(active.global_position.x > x + 10.0, "and answer the controls again")


func test_a_pit_can_knock_out_the_last_sister(ctx: TestContext) -> void:
	var level: Node = ctx.load_room("res://scenes/levels/magic_cliffs.tscn")
	var party: Party = level.get_node("Party")
	await ctx.physics_frames(30)
	var respawns: Array[int] = [0]
	party.team_respawned.connect(func() -> void: respawns[0] += 1)
	for i in 2:
		party.get_active().get_health().take_damage(99)
	party.get_active().get_health().take_damage(party.get_active().get_health().health - 1)
	party.get_active().global_position = Vector2(870, 400)
	await ctx.physics_frames(150)
	ctx.check(respawns[0] == 1, "The team should respawn exactly once (%d)" % respawns[0])
	ctx.check(party.get_active().visible and not party.is_down(party.get_active()), "and be back on stage")
