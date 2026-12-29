extends RefCounted
## Health pickups: a floating heart heals the active sister by 1 when she
## touches it, unless she's at full health (then it waits). Bots can drop one.

const PICKUP_SCENE: PackedScene = preload("res://scenes/props/health_pickup.tscn")
const BOT_SCENE: PackedScene = preload("res://scenes/enemies/patrol_bot.tscn")


func _spawn_pickup(room: Node, at: Vector2) -> HealthPickup:
	var pickup: HealthPickup = PICKUP_SCENE.instantiate()
	pickup.position = at
	room.add_child(pickup)
	return pickup


func _count_pickups(room: Node) -> int:
	return room.get_children().filter(func(n: Node) -> bool: return n is HealthPickup).size()


func test_hurt_sister_heals_on_touch(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	gigi.get_health().take_damage(2)
	var pickup: HealthPickup = _spawn_pickup(room, gigi.global_position)
	await ctx.physics_frames(3)
	ctx.check(gigi.get_health().health == gigi.get_health().max_health - 1, "The heart should restore 1 health (health %d)" % gigi.get_health().health)
	ctx.check(not is_instance_valid(pickup), "A collected heart should disappear")


func test_full_health_leaves_it_for_later(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	var pickup: HealthPickup = _spawn_pickup(room, gigi.global_position)
	await ctx.physics_frames(5)
	ctx.check(is_instance_valid(pickup), "At full health she should leave the heart")
	# Still standing on it when she gets hurt: she should pick it up then.
	gigi.get_health().take_damage(1)
	await ctx.physics_frames(3)
	ctx.check(gigi.get_health().health == gigi.get_health().max_health, "Standing on it after a hit should collect it")
	ctx.check(not is_instance_valid(pickup), "It should be used up then")


func test_healing_is_capped_at_full(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var health: HealthComponent = room.get_node("Gigi").get_health()
	await ctx.physics_frames(5)
	health.take_damage(1)
	ctx.check(health.heal(3) == 1, "Healing past full should only restore what was missing")
	ctx.check(health.health == health.max_health, "Health should stop at the maximum")
	health.take_damage(health.max_health)
	ctx.check(health.heal(1) == 0 and health.is_dead(), "A knocked-out sister can't be healed")


func test_bot_can_drop_a_heart(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	await ctx.physics_frames(5)
	var before: int = _count_pickups(room)
	for chance in [1.0, 0.0]:
		var bot: PatrolBot = BOT_SCENE.instantiate()
		bot.walk_speed = 0.0
		bot.drop_chance = chance
		bot.position = Vector2(200, 234)
		room.add_child(bot)
		await ctx.physics_frames(2)
		bot.get_health().take_damage(bot.get_health().max_health)
		await ctx.physics_frames(3)
	ctx.check(_count_pickups(room) == before + 1, "drop_chance 1 should drop a heart and 0 should not (%d new)" % (_count_pickups(room) - before))


func test_levels_have_hearts_in_open_air(ctx: TestContext) -> void:
	# As high as a standing sister touches, plus the jump all three share.
	var gigi: Sister = load("res://scenes/characters/gigi.tscn").instantiate()
	var reach: float = 40.0 + gigi.jump_height
	gigi.free()
	for level in ["res://scenes/levels/test_room.tscn", "res://scenes/levels/magic_cliffs.tscn", "res://scenes/levels/sunset_harbor.tscn", "res://scenes/levels/neon_city.tscn"]:
		var room: Node = ctx.load_room(level)
		await ctx.physics_frames(2)
		var pickups: Array = room.get_children().filter(func(n: Node) -> bool: return n is HealthPickup)
		ctx.check(not pickups.is_empty(), "%s should have at least one heart" % level.get_file())
		var space: PhysicsDirectSpaceState2D = room.get_viewport().world_2d.direct_space_state
		for pickup: HealthPickup in pickups:
			var point := PhysicsPointQueryParameters2D.new()
			point.position = pickup.global_position
			point.collision_mask = 1
			ctx.check(space.intersect_point(point).is_empty(), "%s: %s should not be inside the ground" % [level.get_file(), pickup.name])
			var ray := PhysicsRayQueryParameters2D.create(pickup.global_position, pickup.global_position + Vector2(0, reach), 1)
			ctx.check(not space.intersect_ray(ray).is_empty(), "%s: %s should hover within one jump of the ground" % [level.get_file(), pickup.name])
		await ctx.reset()
