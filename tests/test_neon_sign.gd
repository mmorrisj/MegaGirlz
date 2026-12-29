extends RefCounted
## NeonSign: a platform that holds her while lit, drops her when dark, and
## flickers in between.

const TOP: float = 184.0


## A sign over the test room's floor, and Gigi just above it.
func _setup(ctx: TestContext, delay: float = 0.0) -> Array:
	var room: Node = ctx.load_room()
	var neon: NeonSign = load("res://scenes/props/neon_sign.tscn").instantiate()
	neon.position = Vector2(240, TOP)
	neon.start_delay = delay
	room.add_child(neon)
	var gigi: Sister = room.get_node("Gigi")
	gigi.global_position = Vector2(240, TOP - 24.0)
	return [neon, gigi]


func test_it_holds_her_while_lit_and_drops_her_when_dark(ctx: TestContext) -> void:
	var setup: Array = _setup(ctx)
	var neon: NeonSign = setup[0]
	var gigi: Sister = setup[1]
	await ctx.physics_frames(110)
	ctx.check(neon.is_lit() and gigi.is_on_floor() and gigi.global_position.y < TOP, "She should stand on it for its whole lit time, flicker included")
	await ctx.physics_frames(30)
	ctx.check(not neon.is_lit() and gigi.global_position.y > TOP, "She should fall through once it's dark (y %.0f)" % gigi.global_position.y)


func test_she_can_jump_up_through_it(ctx: TestContext) -> void:
	var setup: Array = _setup(ctx, 1.0)
	var gigi: Sister = setup[1]
	await ctx.physics_frames(75)
	ctx.check(gigi.is_on_floor() and gigi.global_position.y > TOP, "She should start on the floor below it")
	await ctx.tap_key(KEY_SPACE, 26)
	await ctx.physics_frames(24)
	ctx.check(gigi.is_on_floor() and gigi.global_position.y < TOP, "She should pass up through it and land on top (y %.0f)" % gigi.global_position.y)


func test_it_warns_before_it_goes_dark_without_flashing_fast(ctx: TestContext) -> void:
	var neon: NeonSign = _setup(ctx)[0]
	var flashes: Array[int] = []  # Frames at which it lit up or brightened again.
	var warned_at: int = -1
	var dark_at: int = -1
	var was_bright: bool = true
	for frame in 600:
		await ctx.physics_frames(1)
		if neon.is_bright() and not was_bright:
			flashes.append(frame)
		if was_bright and not neon.is_bright() and warned_at < 0:
			warned_at = frame
		if not neon.is_lit() and dark_at < 0:
			dark_at = frame
		was_bright = neon.is_bright()
	ctx.check(warned_at > 0 and dark_at - warned_at >= 25, "It should flicker for about half a second first (%d frames)" % (dark_at - warned_at))
	ctx.check(flashes.size() >= 4, "It should flicker and light up again (%d times)" % flashes.size())
	for i in range(3, flashes.size()):
		ctx.check(flashes[i] - flashes[i - 3] >= 60, "No more than 3 flashes in a second")


func test_it_buzzes_once_per_warning_and_only_on_screen(ctx: TestContext) -> void:
	var neon: NeonSign = _setup(ctx)[0]
	var buzzes: Array[int] = [0]
	(neon.get_node("Buzz") as SfxPlayer).played.connect(func() -> void: buzzes[0] += 1)
	await ctx.physics_frames(80)
	ctx.check(buzzes[0] == 0, "It should be quiet while it is steadily lit")
	await ctx.physics_frames(60)
	ctx.check(buzzes[0] == 1, "It should buzz once as it flickers (%d)" % buzzes[0])
	neon.position.y = -2000.0
	await ctx.physics_frames(200)
	ctx.check(buzzes[0] == 1, "A sign off screen should stay quiet (%d)" % buzzes[0])
