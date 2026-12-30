extends RefCounted
## What the cannon arm's shot does to what it hits.

const SHOT: PackedScene = preload("res://scenes/projectiles/cannon_shot.tscn")
const PATROL_BOT: PackedScene = preload("res://scenes/enemies/patrol_bot.tscn")
const BOSSES: Dictionary[String, String] = {
	"res://scenes/levels/magic_cliffs.tscn": "GuardianBot",
	"res://scenes/levels/sunset_harbor.tscn": "HarborCrane",
	"res://scenes/levels/neon_city.tscn": "NeonBillboard",
	"res://scenes/levels/heart_tower.tscn": "Hush",
}


func _bot(room: Node, at: Vector2) -> PatrolBot:
	var bot: PatrolBot = PATROL_BOT.instantiate()
	bot.position = at
	room.add_child(bot)
	bot.set_physics_process(false)
	return bot


func _shoot(room: Node, at: Vector2) -> CannonShot:
	var shot: CannonShot = SHOT.instantiate()
	room.add_child(shot)
	shot.global_position = at
	return shot


func test_it_goes_on_through_what_it_destroys(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	room.get_node("PatrolBot").free()
	await ctx.physics_frames(5)
	var first: PatrolBot = _bot(room, Vector2(150, 100))
	var second: PatrolBot = _bot(room, Vector2(200, 100))
	var shot: CannonShot = _shoot(room, Vector2(110, 94))
	await ctx.physics_frames(45)
	ctx.check(not is_instance_valid(first) and not is_instance_valid(second), "One shot should destroy both patrol bots")
	ctx.check(is_instance_valid(shot), "The shot should still be flying")


func test_it_stops_at_what_survives(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	room.get_node("PatrolBot").free()
	await ctx.physics_frames(5)
	var bot: PatrolBot = _bot(room, Vector2(150, 100))
	var health: HealthComponent = bot.get_node("Health")
	health.max_health = 5
	health.restore()
	var shot: CannonShot = _shoot(room, Vector2(110, 94))
	await ctx.physics_frames(30)
	ctx.check(health.health == 2, "It should take 3 health, left %d" % health.health)
	ctx.check(not is_instance_valid(shot), "The shot should break on it")


func test_it_breaks_on_walls(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	await ctx.physics_frames(5)
	var shot: CannonShot = _shoot(room, Vector2(80, 220))
	for i in 170:
		if not is_instance_valid(shot):
			break
		await ctx.physics_frames(1)
	ctx.check(not is_instance_valid(shot), "The crates should stop it")


func test_bosses_take_only_one(ctx: TestContext) -> void:
	for path in BOSSES:
		var level: Node = ctx.load_room(path)
		await ctx.physics_frames(5)
		var boss: Boss = level.find_child(BOSSES[path], true, false)
		ctx.check(boss != null, "%s should have its boss" % path)
		if boss:
			ctx.check(boss._apply_weaknesses(3, CannonArm.ATTACK) == 1, "%s should take 1 from the cannon" % boss.name)
