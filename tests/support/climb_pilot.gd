class_name ClimbPilot
extends RefCounted
## Plays the final stage's timed climb with real buttons, the way a player who
## knows it would. Keeps how far behind the dark was, in seconds, as each step
## was finished.

const GIGI: int = 0
const EVIE: int = 1
const LUCY: int = 2

var ctx: TestContext
var level: Node
## Seconds in hand after each of the six obstacles.
var spare: Array[float] = []

var _party: Party
var _dark: RisingDark


func _init(context: TestContext, stage: Node) -> void:
	ctx = context
	level = stage
	_party = level.get_node("Party")
	_dark = level.get_node("RisingDark")


func who() -> Sister:
	return _party.get_active()


func prop(name: String) -> Node:
	return _dark.get_node("RisingDarkObstacles/" + name)


## Plays up to and including obstacle `last`. Returns whether it got there.
func climb(last: int = 6) -> bool:
	var steps: Array[Callable] = [_first, _second, _third, _fourth, _fifth, _sixth]
	for i in last:
		await steps[i].call()
		if not _dark.is_climbing() and i < 5:
			return false
		spare.append((_dark.get_dark_y() - who().global_position.y - 20.0) / _dark.speed)
	return true


func swap_to(index: int) -> void:
	while _party.members[index] != who():
		await ctx.tap_key(KEY_E)
		await ctx.physics_frames(10)


func walk_to(x: float) -> void:
	var key: Key = KEY_D if who().global_position.x < x else KEY_A
	var side: float = 1.0 if key == KEY_D else -1.0
	ctx.press_key(key)
	for i in 240:
		if (who().global_position.x - x) * side >= 0.0:
			break
		await ctx.physics_frames(1)
	ctx.release_key(key)
	await ctx.physics_frames(2)


## A full jump, steering toward `x` from frame `steer_from`. Ends on landing.
func jump_to(x: float, steer_from: int = 0) -> void:
	await wait_for_screen()
	ctx.press_key(KEY_SPACE)
	var key: Key = KEY_D if who().global_position.x < x else KEY_A
	var side: float = 1.0 if key == KEY_D else -1.0
	var steering: bool = false
	for i in 70:
		if i == steer_from and absf(who().global_position.x - x) > 3.0:
			ctx.press_key(key)
			steering = true
		await ctx.physics_frames(1)
		if steering and (who().global_position.x - x) * side >= 0.0:
			ctx.release_key(key)
		if i > 6 and who().is_on_floor():
			break
	ctx.release_key(key)
	ctx.release_key(KEY_SPACE)
	await ctx.physics_frames(2)


## Until there is room above her for a full jump: the top edge of the screen
## would cut it short.
func wait_for_screen() -> void:
	await wait_for(func() -> bool: return who().global_position.y - who().jump_height > _dark.room.camera_top + 10.0)


func wait_for(ready: Callable) -> void:
	for i in 400:
		# Caught: everything it could wait for is gone.
		if not _dark.is_climbing() or ready.call():
			return
		await ctx.physics_frames(1)


## Evie: slide under the shutter, then up by a ledge that slides.
func _first() -> void:
	await swap_to(EVIE)
	await walk_to(3920)
	ctx.press_key(KEY_D)
	await ctx.tap_key(KEY_L)
	await wait_for(func() -> bool: return (prop("Duct") as SlideDuct).is_lifted())
	ctx.release_key(KEY_D)
	await walk_to(4096)
	await jump_to(4096)
	var ledge: Node2D = prop("LedgeLow")
	await wait_for_screen()
	await wait_for(func() -> bool: return ledge.position.x < 4146.0)
	await jump_to(4142, 12)
	await wait_for_screen()
	await wait_for(func() -> bool: return ledge.position.x > 4184.0)
	await walk_to(ledge.position.x)
	await jump_to(4146, 14)


## Gigi: up through the hatch, then by a sign.
func _second() -> void:
	await swap_to(GIGI)
	await walk_to(3984)
	await jump_to(3950)
	await walk_to(3938)
	ctx.press_key(KEY_W)
	await ctx.physics_frames(2)
	await ctx.tap_key(KEY_J)
	await ctx.physics_frames(4)
	ctx.press_key(KEY_D)
	await ctx.physics_frames(20)
	ctx.release_key(KEY_W)
	await wait_for(func() -> bool: return who().is_on_floor())
	ctx.release_key(KEY_D)
	await walk_to(4076)
	var sign: NeonSign = prop("SignLow")
	await wait_for_screen()
	await wait_for(func() -> bool: return sign.get_lit_time_left() > 1.0)
	await jump_to(4076)
	await jump_to(4036, 14)


## Lucy: over the gap by rope.
func _third() -> void:
	await walk_to(3836)
	await jump_to(3836)
	await jump_to(3836)
	await jump_to(3836)
	await swap_to(LUCY)
	ctx.press_key(KEY_D)
	await wait_for(func() -> bool: return who().global_position.x > 3878.0)
	ctx.press_key(KEY_SPACE)
	await ctx.physics_frames(18)
	ctx.press_key(KEY_L)
	var rope: GrappleAbility = who().get_node("Grapple")
	for i in 240:
		await ctx.physics_frames(1)
		if rope.is_attached() and who().velocity.x > 60.0 and who().velocity.y < -20.0 and who().global_position.x > rope.get_anchor().x + 30.0:
			ctx.release_key(KEY_L)
		if who().is_on_floor():
			break
	for key: Key in [KEY_L, KEY_SPACE, KEY_D]:
		ctx.release_key(key)
	await ctx.physics_frames(2)


## Evie: up by the lift; a star into the far corner opens the gate.
func _fourth() -> void:
	await walk_to(4190)
	var lift: Node2D = prop("Lift")
	await wait_for(func() -> bool: return lift.position.y > -350.0)
	await jump_to(4190)
	await wait_for_screen()
	await wait_for(func() -> bool: return lift.position.y < -428.0)
	await jump_to(4146, 14)
	await swap_to(EVIE)
	await walk_to(4030)
	var corner: Node2D = prop("Switch")
	await wait_for(func() -> bool: return corner.global_position.y > level.get_node("RoomCamera/Climb").camera_top + 16.0)
	ctx.press_key(KEY_W)
	ctx.press_key(KEY_A)
	await ctx.tap_key(KEY_J)
	ctx.release_key(KEY_W)
	await wait_for(func() -> bool: return (corner as StarSwitch).is_on() or who().global_position.x < 3930.0)
	ctx.release_key(KEY_A)
	await walk_to(3862)
	await jump_to(3862)
	await jump_to(3870)
	await jump_to(3898, 14)


## Gigi: through the barrier, then by a ledge that slides.
func _fifth() -> void:
	await swap_to(GIGI)
	await walk_to(3984)
	ctx.press_key(KEY_D)
	await ctx.tap_key(KEY_L)
	await ctx.physics_frames(12)
	ctx.release_key(KEY_D)
	await walk_to(4100)
	var ledge: Node2D = prop("LedgeHigh")
	await wait_for_screen()
	await wait_for(func() -> bool: return ledge.position.x > 4086.0 and ledge.position.x < 4116.0)
	await jump_to(4100)
	await walk_to(ledge.position.x)
	await wait_for_screen()
	await wait_for(func() -> bool: return ledge.position.x > 4152.0)
	await jump_to(4172)
	await jump_to(4134, 12)


## Lucy: down through the cracked floor, under the wall and up a sign.
func _sixth() -> void:
	await swap_to(LUCY)
	await walk_to(4122)
	await jump_to(4096, 12)
	await walk_to(4048)
	await ctx.tap_key(KEY_SPACE, 12)
	await ctx.physics_frames(3)
	await ctx.tap_key(KEY_SPACE, 6)
	await ctx.tap_key(KEY_J)
	await wait_for(func() -> bool: return not (prop("CrackedFloor") as BreakablePanel).is_solid())
	await wait_for(func() -> bool: return who().is_on_floor() and who().global_position.y > -840.0)
	await ctx.physics_frames(14)
	await walk_to(3844)
	await jump_to(3844)
	var sign: NeonSign = prop("SignHigh")
	# Waits here rather than on the sign, until there is room for both jumps.
	await wait_for(func() -> bool: return sign.get_lit_time_left() > 1.2 and _dark.room.camera_top < -1030)
	await jump_to(3844)
	await jump_to(3900, 2)
