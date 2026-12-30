extends RefCounted
## Knock-outs and checkpoints: a sister at 0 health drops out and the next
## one still standing takes over; when the whole team is down it respawns
## at full health at the last checkpoint.

const CHECKPOINT := Vector2(352, 240)  # the test room's checkpoint (on the floor)


func _knock_out(sister: Sister) -> void:
	sister.get_health().take_damage(sister.get_health().max_health)


## Waits out the pause after the last sister falls (Party.respawn_delay).
func _until_respawned(ctx: TestContext, party: Party) -> void:
	for i in 150:
		if not party.is_down(party.get_active()):
			return
		await ctx.physics_frames(1)


func test_knocked_out_sister_hands_over_to_the_next(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var party: Party = room.get_node("Party")
	await ctx.physics_frames(20)
	_knock_out(room.get_node("Gigi"))
	await ctx.physics_frames(2)
	var evie: Sister = room.get_node("Evie")
	ctx.check(party.get_active() == evie, "Evie should take over from a knocked-out Gigi")
	ctx.check(evie.get_hurtbox().is_invulnerable(), "She should arrive safe for a moment")


func test_swaps_skip_knocked_out_sisters(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var party: Party = room.get_node("Party")
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	_knock_out(gigi)
	await ctx.physics_frames(15)
	for key in [KEY_E, KEY_E, KEY_Q, KEY_Q]:
		await ctx.tap_key(key)
		await ctx.physics_frames(15)
		ctx.check(party.get_active() != gigi, "Swapping should never bring back a knocked-out sister")


func test_team_wipe_respawns_at_the_checkpoint_at_full_health(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var party: Party = room.get_node("Party")
	var checkpoint: Checkpoint = room.get_node("Checkpoint")
	await ctx.physics_frames(20)
	party.get_active().global_position = checkpoint.get_respawn_position()
	await ctx.physics_frames(3)
	ctx.check(checkpoint.is_lit(), "Touching the checkpoint should light it")
	var respawned: Array[bool] = [false]
	party.team_respawned.connect(func() -> void: respawned[0] = true)
	party.get_active().global_position = Vector2(80, 220)
	await ctx.physics_frames(3)
	for i in party.members.size():
		_knock_out(party.get_active())
		await ctx.physics_frames(2)
	await _until_respawned(ctx, party)
	ctx.check(respawned[0], "Knocking out all three should respawn the team")
	for sister in party.members:
		ctx.check(sister.get_health().health == sister.get_health().max_health, "%s should be back at full health" % sister.name)
	var active: Sister = party.get_active()
	ctx.check(active.global_position.distance_to(checkpoint.get_respawn_position()) < 2.0,
		"The team should respawn at the checkpoint (at %s)" % active.global_position)
	ctx.check(active.get_hurtbox().is_invulnerable(), "They should be safe for a moment after respawning")


func test_without_a_checkpoint_the_team_respawns_at_the_start(ctx: TestContext) -> void:
	var room: Node = ctx.load_room()
	var party: Party = room.get_node("Party")
	await ctx.physics_frames(20)
	var start: Vector2 = party.respawn_point
	party.get_active().global_position = Vector2(200, 220)
	for i in party.members.size():
		_knock_out(party.get_active())
		await ctx.physics_frames(2)
	await _until_respawned(ctx, party)
	ctx.check(party.get_active().global_position.distance_to(start) < 2.0, "With no checkpoint reached, the team respawns where it started")


func test_a_later_checkpoint_replaces_the_earlier_one(ctx: TestContext) -> void:
	var level: Node = ctx.load_room("res://scenes/levels/magic_cliffs.tscn")
	var party: Party = level.get_node("Party")
	var hills: Checkpoint = level.get_node("CheckpointHills")
	var plateau: Checkpoint = level.get_node("CheckpointPlateau")
	await ctx.physics_frames(20)
	party.get_active().global_position = hills.get_respawn_position()
	await ctx.physics_frames(3)
	party.get_active().global_position = plateau.get_respawn_position()
	await ctx.physics_frames(3)
	ctx.check(plateau.is_lit() and not hills.is_lit(), "Only the latest checkpoint should be lit")
	ctx.check(party.respawn_point == plateau.get_respawn_position(), "The latest checkpoint should be the respawn point")


func test_falling_after_a_checkpoint_returns_there(ctx: TestContext) -> void:
	var level: Node = ctx.load_room("res://scenes/levels/magic_cliffs.tscn")
	var party: Party = level.get_node("Party")
	var hills: Checkpoint = level.get_node("CheckpointHills")
	await ctx.physics_frames(20)
	party.get_active().global_position = hills.get_respawn_position()
	await ctx.physics_frames(3)
	party.get_active().global_position = Vector2(870, 400)  # in the first pit
	await ctx.physics_frames(2)
	ctx.check(party.get_active().global_position.distance_to(hills.get_respawn_position()) < 2.0,
		"Falling into a pit should return her to the last checkpoint")


## Regression: a real hit knocks her out inside a physics callback, where
## Godot refuses to switch collision shapes. The next sister then had no
## collision and fell through every floor, one sister after the other.
func test_the_next_sister_lands_after_an_enemy_knocks_one_out(ctx: TestContext) -> void:
	await _check_hand_over_on_the_floor(ctx, "res://scenes/enemies/patrol_bot.tscn")


func test_the_next_sister_lands_after_a_shot_knocks_one_out(ctx: TestContext) -> void:
	await _check_hand_over_on_the_floor(ctx, "res://scenes/projectiles/energy_pellet.tscn")


## Lets the thing in `scene_path` knock out every sister in turn.
func _check_hand_over_on_the_floor(ctx: TestContext, scene_path: String) -> void:
	var room: Node = ctx.load_room()
	var party: Party = room.get_node("Party")
	await ctx.physics_frames(20)
	var start: Vector2 = party.get_active().global_position
	for count in party.members.size():
		var sister: Sister = party.get_active()
		sister.get_health().take_damage(sister.get_health().max_health - 1)
		var threat: Node2D = (load(scene_path) as PackedScene).instantiate()
		threat.position = sister.global_position
		room.add_child(threat)
		for i in 90:
			if party.is_down(sister):
				break
			await ctx.physics_frames(1)
		threat.queue_free()
		ctx.check(party.is_down(sister), "%s should be knocked out by the hit" % sister.name)
		if count == party.members.size() - 1:
			await _until_respawned(ctx, party)
		await ctx.physics_frames(80)  # past the hand-over's safe moment
		var next: Sister = party.get_active()
		ctx.check(next.is_on_floor() and absf(next.global_position.y - start.y) < 2.0,
			"%s should stand on the floor after %s went down (at %s)" % [next.name, sister.name, next.global_position])
