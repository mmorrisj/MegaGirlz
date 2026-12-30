class_name TowerRooms
extends RefCounted
## Shared by the tests of the final stage's three rooms.

const LEVEL: String = "res://scenes/levels/heart_tower.tscn"
## Frames into a jump at which to try a mid-air move.
const TRY_FRAMES: Array[int] = [8, 14, 20, 26, 32, 38]


## The level without its bots, with sister `index` standing at `feet`.
static func enter(ctx: TestContext, index: int, feet: Vector2) -> Node:
	ctx.tree.paused = false  # An earlier test may have ended mid-scroll.
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(10)
	for node in level.get_children():
		if node is PatrolBot or node is TurretBot or node is SwoopBot:
			node.queue_free()
	await place(ctx, level, index, feet)
	return level


static func place(ctx: TestContext, level: Node, index: int, feet: Vector2) -> void:
	var party: Party = level.get_node("Party")
	for sister in party.members:
		sister.get_health().restore()
	while party.members[index] != party.get_active():
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(20)
	party.get_active().velocity = Vector2.ZERO
	party.get_active().global_position = feet - Vector2(0, 21)
	await ctx.physics_frames(15)


static func who(level: Node) -> Sister:
	return (level.get_node("Party") as Party).get_active()


static func tap_with(ctx: TestContext, held: Array[Key], key: Key, frames: int = 2) -> void:
	for hold in held:
		ctx.press_key(hold)
	await ctx.physics_frames(2)
	await ctx.tap_key(key, frames)
	for hold in held:
		ctx.release_key(hold)
