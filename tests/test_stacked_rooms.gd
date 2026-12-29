extends RefCounted
## Rooms stacked on top of each other, in a small level built here: a lower
## and an upper screen that share a ledge at y 56. Going up, the screen
## scrolls when she lands on it; going down, as soon as she drops below it.

const LEDGE_Y: float = 56.0
## Standing on a surface, her origin is this far above it.
const STAND: float = 20.0


## [level, gigi, room camera, camera], with Gigi on the step under the ledge.
func _setup(ctx: TestContext) -> Array:
	var level := Node2D.new()
	_add_block(level, Rect2(0, 240, 480, 40), false)
	_add_block(level, Rect2(200, 112, 100, 8), true)
	_add_block(level, Rect2(200, LEDGE_Y, 100, 8), true)
	var gigi: Sister = load("res://scenes/characters/gigi.tscn").instantiate()
	gigi.position = Vector2(250, 112 - STAND - 2)
	level.add_child(gigi)
	var party := Party.new()
	party.members = [gigi] as Array[Sister]
	level.add_child(party)
	var camera := Camera2D.new()
	camera.position = Vector2(240, 135)
	level.add_child(camera)
	var room_camera := RoomCamera.new()
	room_camera.camera = camera
	room_camera.party = party
	var pan := CameraLimitsPan.new()
	pan.name = "CameraPan"
	room_camera.add_child(pan)
	room_camera.add_child(_room("Lower", 56, 400, 0))
	room_camera.add_child(_room("Upper", -300, 56, -190))
	level.add_child(room_camera)
	ctx.add_room(level)
	await ctx.physics_frames(20)
	return [level, gigi, room_camera, camera]


func _add_block(level: Node2D, area: Rect2, one_way: bool) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = area.size
	shape.shape = rectangle
	shape.one_way_collision = one_way
	body.position = area.get_center()
	body.add_child(shape)
	level.add_child(body)


func _room(room_name: String, top: int, bottom: int, camera_top: int) -> CameraRoom:
	var room := CameraRoom.new()
	room.name = room_name
	room.stacked = true
	room.area_top = top
	room.area_bottom = bottom
	room.camera_top = camera_top
	room.camera_bottom = camera_top + 270
	return room


func _view_y(camera: Camera2D) -> float:
	return camera.get_screen_center_position().y - camera.offset.y


## Waits for a scroll to start and end. Returns [it happened, biggest step].
func _watch_scroll(ctx: TestContext, camera: Camera2D) -> Array:
	var froze: bool = false
	var biggest: float = 0.0
	var last: float = _view_y(camera)
	for i in 200:
		await ctx.physics_frames(1)
		var now: float = _view_y(camera)
		biggest = maxf(biggest, absf(now - last))
		last = now
		if ctx.tree.paused:
			froze = true
		elif froze:
			break
	return [froze, biggest]


func _climb(ctx: TestContext, setup: Array) -> Array:
	ctx.press_key(KEY_SPACE)
	var scroll: Array = await _watch_scroll(ctx, setup[3])
	ctx.release_key(KEY_SPACE)
	return scroll


func test_landing_on_the_ledge_scrolls_up(ctx: TestContext) -> void:
	var setup: Array = await _setup(ctx)
	var gigi: Sister = setup[1]
	var rooms: RoomCamera = setup[2]
	ctx.check(rooms.current_room.name == &"Lower" and _view_y(setup[3]) == 135.0, "She should start in the lower room")
	var scroll: Array = await _climb(ctx, setup)
	ctx.check(scroll[0], "Landing on the ledge should freeze the game and scroll")
	ctx.check(not ctx.tree.paused and rooms.current_room.name == &"Upper", "Then the upper room should be on")
	ctx.check(_view_y(setup[3]) == -55.0, "with the camera on it (%.0f)" % _view_y(setup[3]))
	ctx.check(scroll[1] <= 8.0, "It should scroll, not jump (biggest step %.0f px)" % scroll[1])
	ctx.check(gigi.is_on_floor() and gigi.global_position.y < LEDGE_Y, "She should be standing on the ledge")


func test_a_jump_that_falls_short_does_not_scroll(ctx: TestContext) -> void:
	var setup: Array = await _setup(ctx)
	var gigi: Sister = setup[1]
	# A nudge short of a full jump: past the edge, but not onto the ledge.
	gigi.velocity.y = -sqrt(2.0 * gigi._get_rise_gravity() * 45.0)
	var highest: float = gigi.global_position.y
	var froze: bool = false
	for i in 60:
		await ctx.physics_frames(1)
		highest = minf(highest, gigi.global_position.y)
		froze = froze or ctx.tree.paused
	ctx.check(highest < LEDGE_Y and highest > LEDGE_Y - STAND, "She should pass the edge without reaching the ledge (y %.0f)" % highest)
	ctx.check(not froze and (setup[2] as RoomCamera).current_room.name == &"Lower", "The screen should stay put")


func test_dropping_off_the_ledge_scrolls_down_unharmed(ctx: TestContext) -> void:
	var setup: Array = await _setup(ctx)
	var gigi: Sister = setup[1]
	await _climb(ctx, setup)
	await ctx.physics_frames(5)
	var health: int = gigi.get_health().health
	ctx.press_key(KEY_D)
	var scroll: Array = await _watch_scroll(ctx, setup[3])
	ctx.release_key(KEY_D)
	ctx.check(scroll[0] and (setup[2] as RoomCamera).current_room.name == &"Lower", "Falling off should scroll back down")
	ctx.check(_view_y(setup[3]) == 135.0, "to the lower room's screen (%.0f)" % _view_y(setup[3]))
	var froze_again: bool = false
	for i in 90:
		await ctx.physics_frames(1)
		froze_again = froze_again or ctx.tree.paused
	ctx.check(gigi.is_on_floor() and absf(gigi.global_position.y - (240.0 - STAND)) < 4.0, "She should land on the floor (y %.0f)" % gigi.global_position.y)
	ctx.check(not froze_again and gigi.get_health().health == health, "without another scroll or losing health")


func test_a_respawn_in_the_other_room_cuts(ctx: TestContext) -> void:
	var setup: Array = await _setup(ctx)
	await _climb(ctx, setup)
	await ctx.physics_frames(5)
	(setup[0].get_child(4) as Party).respawn_team()
	var froze: bool = false
	for i in 5:
		await ctx.physics_frames(1)
		froze = froze or ctx.tree.paused
	ctx.check(not froze, "A respawn should not scroll")
	ctx.check((setup[2] as RoomCamera).current_room.name == &"Lower" and _view_y(setup[3]) == 135.0, "It should cut to the lower room")


func test_the_pause_menu_waits_for_the_scroll(ctx: TestContext) -> void:
	var setup: Array = await _setup(ctx)
	var menu: PauseMenu = load("res://scenes/ui/pause_menu.tscn").instantiate()
	menu.enabled = true
	setup[0].add_child(menu)
	ctx.press_key(KEY_SPACE)
	for i in 100:
		await ctx.physics_frames(1)
		if ctx.tree.paused:
			break
	ctx.release_key(KEY_SPACE)
	await ctx.tap_key(KEY_ENTER)
	ctx.check((setup[2] as RoomCamera).is_transitioning() and not menu.is_open, "Pause should do nothing during the scroll")
	await ctx.physics_frames(60)
	ctx.check(not ctx.tree.paused and (setup[2] as RoomCamera).current_room.name == &"Upper", "The scroll should finish as usual")


func test_side_by_side_rooms_keep_the_cameras_height(ctx: TestContext) -> void:
	for path: String in ["res://scenes/levels/magic_cliffs.tscn", "res://scenes/levels/sunset_harbor.tscn"]:
		var level: Node = load(path).instantiate()
		var camera: Camera2D = level.get_node("Camera2D")
		var before := Vector2i(camera.limit_top, camera.limit_bottom)
		ctx.add_room(level)
		await ctx.physics_frames(3)
		var rooms: RoomCamera = level.get_node("RoomCamera")
		var last: CameraRoom = rooms.get_child(rooms.get_child_count() - 1)
		var gigi: Sister = level.get_node("Gigi")
		gigi.global_position.x = last.area_left + 60.0
		await ctx.physics_frames(3)
		ctx.check(rooms.current_room == last and not last.stacked, "%s: she should be in the last room" % level.name)
		ctx.check(Vector2i(camera.limit_top, camera.limit_bottom) == before, "%s: the camera's height should not change" % level.name)
