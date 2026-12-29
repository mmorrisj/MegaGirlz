extends RefCounted
## Neon City's tower: three stacked screens climbed on ledges and neon signs
## (see test_neon_sign.gd), up to the roof.

const LEVEL: String = "res://scenes/levels/neon_city.tscn"


func _load(ctx: TestContext) -> Node:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(30)
	return level


func _on_stage(ctx: TestContext, level: Node, swaps: int) -> Sister:
	for i in swaps:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(20)
	return (level.get_node("Party") as Party).get_active()


## Walks to an x on the ledge she stands on.
func _walk_to(ctx: TestContext, sister: Sister, x: float) -> void:
	var key: Key = KEY_D if x > sister.global_position.x else KEY_A
	ctx.press_key(key)
	for i in 200:
		if absf(sister.global_position.x - x) < 3.0:
			break
		await ctx.physics_frames(1)
	ctx.release_key(key)
	await ctx.physics_frames(4)


## One full jump from x `from` to x `to`, waiting for a sign to light first.
## True if she ends up standing at `height`.
func _hop(ctx: TestContext, sister: Sister, from: float, to: float, height: float, neon: NeonSign = null) -> bool:
	await _walk_to(ctx, sister, from)
	for i in 400:
		if neon == null or neon.get_lit_time_left() > 1.1:
			break
		await ctx.physics_frames(1)
	var key: Key = KEY_D if to > from else KEY_A
	ctx.press_key(KEY_SPACE)
	ctx.press_key(key)
	var steering: bool = true
	for i in 90:
		await ctx.physics_frames(1)
		if steering and (to - sister.global_position.x) * signf(to - from) <= 4.0:
			ctx.release_key(key)
			steering = false
		if i > 5 and not ctx.tree.paused and sister.is_on_floor():
			break
	if steering:
		ctx.release_key(key)
	ctx.release_key(KEY_SPACE)
	while ctx.tree.paused:
		await ctx.physics_frames(1)
	return sister.is_on_floor() and absf(sister.global_position.y + 20.0 - height) < 3.0


func test_each_sister_can_climb_the_tower_with_the_shared_jump(ctx: TestContext) -> void:
	for turns in 3:
		var level: Node = await _load(ctx)
		var sister: Sister = await _on_stage(ctx, level, turns)
		if turns > 0:
			# Gigi climbs with the signs' real timing. The others only need to
			# show they can make the jumps, so theirs stay lit: tests run in
			# real time, and waiting for signs is most of a climb.
			for neon in level.get_children().filter(func(n: Node) -> bool: return n is NeonSign):
				neon.lit_time = 1000.0
		sister.global_position = Vector2(1330, 186)
		await ctx.physics_frames(10)
		# From x, to x, height of the ledge or sign, sign.
		var hops: Array[Array] = [
			[1338, 1360, 160, ""],
			[1396, 1452, 128, ""],
			[1494, 1552, 88, "NeonSignTower1"],
			[1568, 1572, 48, ""],
			[1590, 1570, 0, ""],
			[1532, 1484, -40, "NeonSignTower2Low"],
			[1450, 1412, -80, ""],
			[1412, 1462, -120, "NeonSignTower2High"],
			[1476, 1480, -160, ""],
			[1634, 1662, -208, ""],
			[1660, 1618, -248, "NeonSignTower3Low"],
			[1588, 1546, -288, "NeonSignTower3High"],
			[1516, 1460, -336, ""],
			[1440, 1436, -368, ""],
		]
		var reached: int = 0
		for hop in hops:
			var neon: NeonSign = level.get_node(hop[3]) if hop[3] else null
			if not await _hop(ctx, sister, hop[0], hop[1], hop[2], neon):
				break
			reached += 1
		ctx.check(reached == hops.size(), "%s should climb to the roof (stopped after %d of %d jumps, at %s)" % [sister.name, reached, hops.size(), sister.global_position])
		var camera: RoomCamera = level.get_node("RoomCamera")
		ctx.check(camera.current_room == level.get_node("RoomCamera/Roof"), "and the camera should follow her up")
		await _walk_to(ctx, sister, 1716)
		await ctx.physics_frames(10)
		ctx.check((level.get_node("CheckpointRoof") as Checkpoint).is_lit() and (level.get_node("StageDoor") as StageDoor).is_used, "%s should pass the checkpoint and reach the door" % sister.name)
		ctx.check(sister.get_health().health == sister.get_health().max_health, "The climb should cost no health")


func test_a_fall_in_the_tower_costs_height_not_health(ctx: TestContext) -> void:
	var level: Node = await _load(ctx)
	var gigi: Sister = level.get_node("Gigi")
	for neon in level.get_children().filter(func(n: Node) -> bool: return n is NeonSign):
		neon.lit_time = 0.01  # All dark, so she falls through every sign.
		neon.flicker_time = 0.0
		neon.dark_time = 100.0
	await ctx.physics_frames(5)
	# From just above each sign to the ledge that catches her.
	for fall: Array in [["Tower1", 208], ["Tower2Low", 48], ["Tower2High", 48], ["Tower3Low", -160], ["Tower3High", -160]]:
		var neon: NeonSign = level.get_node("NeonSign" + fall[0])
		gigi.global_position = neon.global_position + Vector2(0, -30)
		gigi.velocity = Vector2.ZERO
		await ctx.physics_frames(90)
		ctx.check(gigi.is_on_floor() and absf(gigi.global_position.y + 20.0 - fall[1]) < 3.0, "A fall from %s should end on the ledge at %d (she is at %s)" % [neon.name, fall[1], gigi.global_position])
	ctx.check(gigi.get_health().health == gigi.get_health().max_health, "Falling should cost no health")
