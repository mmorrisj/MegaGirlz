extends RefCounted
## A ledge that glides to and fro.


func _room(ctx: TestContext) -> SlidingLedge:
	var level: Node = await TowerRooms.enter(ctx, 0, Vector2(120, 208))
	var ledge: SlidingLedge = (load("res://scenes/props/sliding_ledge.tscn") as PackedScene).instantiate()
	ledge.position = Vector2(200, 150)
	ledge.travel = Vector2(80, 0)
	level.add_child(ledge)
	await ctx.physics_frames(2)
	return ledge


func test_it_carries_her(ctx: TestContext) -> void:
	var ledge: SlidingLedge = await _room(ctx)
	var gigi: Sister = TowerRooms.who(ledge.get_parent())
	gigi.global_position = ledge.position - Vector2(0, 21)
	await ctx.physics_frames(150)
	ctx.check(ledge.position.x > 270.0, "It should be at the far end (%s)" % ledge.position)
	ctx.check(gigi.is_on_floor() and absf(gigi.global_position.x - ledge.position.x) < 8.0, "She should ride along (%.1f on %.1f)" % [gigi.global_position.x, ledge.position.x])


func test_a_lift_carries_her_up_and_down(ctx: TestContext) -> void:
	var ledge: SlidingLedge = await _room(ctx)
	ledge.travel = Vector2(0, -60)
	var gigi: Sister = TowerRooms.who(ledge.get_parent())
	gigi.global_position = ledge.position - Vector2(0, 21)
	await ctx.physics_frames(10)
	for i in 300:
		await ctx.physics_frames(1)
		ctx.check(absf(gigi.global_position.y + 20.0 - ledge.position.y) < 4.0, "She should stay on it (%.1f on %.1f)" % [gigi.global_position.y + 20.0, ledge.position.y])


func test_she_can_jump_up_through_it(ctx: TestContext) -> void:
	var ledge: SlidingLedge = await _room(ctx)
	var gigi: Sister = TowerRooms.who(ledge.get_parent())
	gigi.global_position = Vector2(205, 187)
	await ctx.physics_frames(3)
	await ctx.tap_key(KEY_SPACE, 30)
	await ctx.physics_frames(20)
	ctx.check(gigi.is_on_floor() and gigi.global_position.y < 135.0, "She should land on top (%s)" % gigi.global_position)
