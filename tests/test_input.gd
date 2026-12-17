extends RefCounted
## Per-player input: each device drives only the player slot bound to it.


func test_keyboard_drives_only_player_one(ctx: TestContext) -> void:
	InputBindings.bind_joypad(1, 0)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(1)
	ctx.check(Input.is_action_pressed(&"p1_jump"), "Space should press p1_jump")
	ctx.check(not Input.is_action_pressed(&"p2_jump"), "Space should not press p2_jump")


func test_joypad_drives_only_its_player(ctx: TestContext) -> void:
	InputBindings.bind_joypad(1, 0)
	ctx.joy_button(0, JOY_BUTTON_A, true)
	await ctx.physics_frames(1)
	ctx.check(Input.is_action_pressed(&"p2_jump"), "Joypad 0 A should press p2_jump")
	ctx.check(not Input.is_action_pressed(&"p1_jump"), "Joypad 0 A should not press p1_jump")
	ctx.joy_button(0, JOY_BUTTON_A, false)
	ctx.joy_button(1, JOY_BUTTON_A, true)
	await ctx.physics_frames(1)
	ctx.check(not Input.is_action_pressed(&"p2_jump"), "Joypad 1 should not drive player 2")
	ctx.joy_button(1, JOY_BUTTON_A, false)


func test_joypad_stick_moves(ctx: TestContext) -> void:
	InputBindings.bind_joypad(1, 0)
	var input := PlayerInput.new(1)
	ctx.joy_axis(0, JOY_AXIS_LEFT_X, -0.8)
	await ctx.physics_frames(1)
	ctx.check(input.get_move_axis() < 0.0, "Stick left should give a negative move axis")
	ctx.joy_axis(0, JOY_AXIS_LEFT_X, 0.0)
	await ctx.physics_frames(1)
	ctx.check(is_zero_approx(input.get_move_axis()), "Centered stick should give zero")


func test_player_one_uses_keyboard_and_first_controller(ctx: TestContext) -> void:
	var joypads: Array[int] = [5, 3]
	PlayerManager.bind_player_one(joypads)
	ctx.check(PlayerManager.player_one_joypad == 3, "The lowest connected controller should drive player 1")
	ctx.joy_button(3, JOY_BUTTON_A, true)
	await ctx.physics_frames(1)
	ctx.check(Input.is_action_pressed(&"p1_jump"), "Controller 3's A should jump for player 1")
	ctx.joy_button(3, JOY_BUTTON_A, false)
	ctx.joy_button(5, JOY_BUTTON_A, true)
	await ctx.physics_frames(1)
	ctx.check(not Input.is_action_pressed(&"p1_jump"), "A second controller should not drive player 1")
	ctx.joy_button(5, JOY_BUTTON_A, false)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(1)
	ctx.check(Input.is_action_pressed(&"p1_jump"), "The keyboard should still work alongside the controller")
	ctx.release_key(KEY_SPACE)
	# Unplugged: back to the keyboard alone.
	var none: Array[int] = []
	PlayerManager.bind_player_one(none)
	ctx.check(PlayerManager.player_one_joypad == -1, "With no controller, player 1 has none")
	ctx.joy_button(3, JOY_BUTTON_A, true)
	await ctx.physics_frames(1)
	ctx.check(not Input.is_action_pressed(&"p1_jump"), "An unplugged controller should no longer drive player 1")
	ctx.joy_button(3, JOY_BUTTON_A, false)
	PlayerManager.bind_player_one(Input.get_connected_joypads())


func test_controller_plays_the_game(ctx: TestContext) -> void:
	var joypads: Array[int] = [0]
	PlayerManager.bind_player_one(joypads)
	var room: Node = ctx.load_room()
	var gigi: Sister = room.get_node("Gigi")
	await ctx.physics_frames(20)
	# Jump where she starts: a few steps right there is a ledge overhead.
	var floor_y: float = gigi.global_position.y
	ctx.joy_button(0, JOY_BUTTON_A, true)
	await ctx.physics_frames(8)
	ctx.joy_button(0, JOY_BUTTON_A, false)
	ctx.check(gigi.global_position.y < floor_y - 20.0, "A should make her jump (rose %.0f)" % (floor_y - gigi.global_position.y))
	await ctx.physics_frames(40)
	var start_x: float = gigi.global_position.x
	ctx.joy_axis(0, JOY_AXIS_LEFT_X, 1.0)
	await ctx.physics_frames(20)
	ctx.joy_axis(0, JOY_AXIS_LEFT_X, 0.0)
	ctx.check(gigi.global_position.x > start_x + 20.0, "The stick should run Gigi right (moved %.0f)" % (gigi.global_position.x - start_x))
	await ctx.physics_frames(5)
	ctx.joy_button(0, JOY_BUTTON_RIGHT_SHOULDER, true)
	await ctx.physics_frames(2)
	ctx.joy_button(0, JOY_BUTTON_RIGHT_SHOULDER, false)
	await ctx.physics_frames(2)
	ctx.check((room.get_node("Party") as Party).get_active().name == &"Evie", "The right shoulder should swap to Evie")
	PlayerManager.bind_player_one(Input.get_connected_joypads())
