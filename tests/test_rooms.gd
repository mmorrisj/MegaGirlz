extends RefCounted
## Fixed-screen rooms and Mega Man style transitions: Magic Cliffs scrolls up
## to the boss door at x 3320, then the screen scrolls over to the boss room,
## one fixed screen.

const LEVEL: String = "res://scenes/levels/magic_cliffs.tscn"
const DOOR_X: float = 3320.0


## Gigi on the plateau a little before the boss door, made untouchable.
func _before_door(ctx: TestContext) -> Array:
	var level: Node = ctx.load_room(LEVEL)
	var gigi: Sister = level.get_node("Gigi")
	await ctx.physics_frames(2)
	gigi.global_position = Vector2(3252, 1466)
	gigi.get_hurtbox().make_invulnerable(100.0)
	await ctx.physics_frames(20)
	return [level, gigi, level.get_node("RoomCamera"), level.get_node("Camera2D")]


## Where the view is centered, leaving out screen shake (camera offset).
func _view_x(camera: Camera2D) -> float:
	return camera.get_screen_center_position().x - camera.offset.x


func test_rooms_cover_the_stage_without_gaps(ctx: TestContext) -> void:
	var level: Node = ctx.load_room(LEVEL)
	await ctx.physics_frames(1)
	var cliffs: CameraRoom = level.get_node("RoomCamera/Cliffs")
	var boss_room: CameraRoom = level.get_node("RoomCamera/BossRoom")
	var rooms: Array = level.get_node("RoomCamera").get_children().filter(func(node: Node) -> bool: return node is CameraRoom)
	for i in rooms.size() - 1:
		ctx.check(rooms[i].area_right == rooms[i + 1].area_left, "%s should meet %s" % [rooms[i].name, rooms[i + 1].name])
	ctx.check(rooms.size() == 4 and boss_room.area_left == DOOR_X, "The last of the four should start at the door")
	ctx.check(boss_room.camera_right - boss_room.camera_left == 480, "The boss room should be exactly one screen")
	var room_camera: RoomCamera = level.get_node("RoomCamera")
	ctx.check(room_camera.current_room == cliffs, "The stage should start in the cliffs room")


func test_cliffs_camera_stops_at_the_door(ctx: TestContext) -> void:
	var setup: Array = await _before_door(ctx)
	var camera: Camera2D = setup[3]
	await ctx.physics_frames(5)
	ctx.check(_view_x(camera) + 240.0 <= DOOR_X + 0.5, "The boss room should stay hidden until she goes through")


func test_walking_through_the_door_scrolls_to_the_boss_room(ctx: TestContext) -> void:
	var setup: Array = await _before_door(ctx)
	var gigi: Sister = setup[1]
	var room_camera: RoomCamera = setup[2]
	var camera: Camera2D = setup[3]
	var boss_room: CameraRoom = room_camera.get_node("BossRoom")
	var boss: GuardianBot = setup[0].get_node("GuardianBot")
	var froze: bool = false
	var boss_moved_while_frozen: bool = false
	var biggest_step: float = 0.0
	var last: float = _view_x(camera)
	ctx.press_key(KEY_D)
	for i in 240:
		await ctx.physics_frames(1)
		var now: float = _view_x(camera)
		biggest_step = maxf(biggest_step, absf(now - last))
		last = now
		if ctx.tree.paused:
			froze = true
			ctx.release_key(KEY_D)
		if froze and not ctx.tree.paused:
			break
	ctx.release_key(KEY_D)
	ctx.check(froze, "Crossing the door should freeze the game")
	ctx.check(not ctx.tree.paused, "The game should resume after the scroll")
	ctx.check(room_camera.current_room == boss_room, "She should now be in the boss room")
	ctx.check(camera.limit_left == boss_room.camera_left and camera.limit_right == boss_room.camera_right,
		"The camera should hold the boss room's limits")
	ctx.check(biggest_step <= 8.0, "The screen should scroll, not jump (biggest step %.0f px)" % biggest_step)
	ctx.check(gigi.global_position.x >= DOOR_X + room_camera.walk_in - 8.0,
		"She should walk in clear of the door (x %.0f)" % gigi.global_position.x)
	await ctx.physics_frames(3)
	ctx.check(setup[0].get_node("BossArena").state == BossArena.State.FIGHTING,
		"Walking in should start the fight")


func test_respawn_cuts_back_without_a_scroll(ctx: TestContext) -> void:
	var setup: Array = await _before_door(ctx)
	var level: Node = setup[0]
	var gigi: Sister = setup[1]
	var room_camera: RoomCamera = setup[2]
	var camera: Camera2D = setup[3]
	# Teleport into the boss room: a cut, not a transition.
	gigi.global_position = Vector2(3392, 1466)
	await ctx.physics_frames(2)
	ctx.check(not ctx.tree.paused, "A teleport should not freeze the game")
	ctx.check(room_camera.current_room == room_camera.get_node("BossRoom"), "The camera should cut to the boss room")
	# A team wipe sends her back to the checkpoint in the cliffs room.
	(level.get_node("Party") as Party).respawn_team()
	await ctx.physics_frames(2)
	ctx.check(not ctx.tree.paused, "Respawning should not freeze the game")
	ctx.check(room_camera.current_room == room_camera.get_node("Cliffs"), "The camera should cut back to the cliffs")
	ctx.check(camera.limit_right == room_camera.get_node("Cliffs").camera_right, "with the cliffs' limits")
