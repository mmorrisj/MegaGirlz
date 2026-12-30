class_name HushFight
extends RefCounted
## Shared by the tests of the last boss: her arena, with one sister in it.

const LEVEL: String = "res://scenes/levels/heart_tower.tscn"
const FLOOR_Y: float = -992.0


## The stage with sister `index` on the arena's floor at `x`. Its trigger is
## off, so each test starts what it wants itself. Untouchable unless `hurtable`.
static func enter(ctx: TestContext, index: int, x: float, hurtable: bool = false) -> Node:
	ctx.tree.paused = false  # An earlier test may have ended mid-scroll.
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(5)
	(level.get_node("RisingDark") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(level.get_node("BossArena/Trigger") as Area2D).monitoring = false
	for i in index:
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(20)
	var sister: Sister = who(level)
	sister.velocity = Vector2.ZERO
	sister.global_position = Vector2(x, FLOOR_Y - 21.0)
	if not hurtable:
		sister.get_hurtbox().make_invulnerable(200.0)
	await ctx.physics_frames(10)
	return level


static func who(level: Node) -> Sister:
	return (level.get_node("Party") as Party).get_active()


static func boss(level: Node) -> Hush:
	return level.get_node("Hush")


## Has her announce `style` now, with no other linked to it.
static func warn(hush: Hush, style: Hush.Style) -> void:
	hush._links_left = 1
	hush._warn(style)


static func until(ctx: TestContext, hush: Hush, state: Hush.State, frames: int = 400) -> bool:
	for i in frames:
		if hush.state == state:
			return true
		await ctx.physics_frames(1)
	return false


static func lost(health: HealthComponent) -> int:
	return health.max_health - health.health
