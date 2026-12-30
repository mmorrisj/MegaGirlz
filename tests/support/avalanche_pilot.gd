class_name AvalanchePilot
extends RefCounted
## Plays the avalanche with real buttons, the way a player who knows it would:
## any sister between the cave-ins, and Lucy on the rope.

const GIGI: int = 0
const EVIE: int = 1
const LUCY: int = 2
## The left edge of the shaft's inside, in pixels, and of its 26 columns.
const LEFT: float = 2384.0
const ROW: float = 16.0

var ctx: TestContext
var party: Party
var avalanche: Avalanche
## How far the rock was behind when each part was finished.
var leads: Array[float] = []
var nearest: float = INF
## Times she caught the rope.
var swings: int = 0


func _init(context: TestContext, level: Node) -> void:
	ctx = context
	party = level.get_node("Party")
	avalanche = level.get_node("Avalanche")


func who() -> Sister:
	return party.get_active()


func prop(name: String) -> Node:
	return avalanche.get_props().get_node(name)


## The middle of a column of the shaft.
static func column(index: float) -> float:
	return LEFT + index * ROW + 8.0


func swap_to(index: int) -> void:
	for i in 6:
		if party.members[index] == who():
			return
		await ctx.tap_key(KEY_E)
		await step(12)


func step(frames: int = 1) -> void:
	for i in frames:
		await ctx.physics_frames(1)
		if avalanche.floor_piece.is_broken() and avalanche.is_running() and who().global_position.y > 200.0:
			nearest = minf(nearest, who().global_position.y - avalanche.get_rock_y())


func walk_in() -> void:
	ctx.press_key(KEY_D)
	for i in 200:
		await step()
		if avalanche.is_running():
			break
	await step(30)
	ctx.release_key(KEY_D)


## Runs toward column `to` until she is there or has dropped below `row`.
## Hops over what she bumps into, and waits for boulders to land.
func run(to: float, row: float = INF, frames: int = 400) -> void:
	var goal: float = column(to)
	var side: int = 1 if goal > who().global_position.x else -1
	var key: Key = KEY_D if side == 1 else KEY_A
	var at_wall: int = 0
	for i in frames:
		if not avalanche.is_running() or (goal - who().global_position.x) * side <= 0.0 or who().global_position.y > row * ROW:
			break
		if _boulder_ahead(side):
			ctx.release_key(key)
		else:
			ctx.press_key(key)
		await step()
		at_wall = at_wall + 1 if who().is_on_wall() else 0
		if at_wall > 1 and who().is_on_floor():
			ctx.press_key(KEY_SPACE)
			await step(12)
			ctx.release_key(KEY_SPACE)
	ctx.release_key(key)


func _boulder_ahead(side: int) -> bool:
	for node in avalanche.get_props().get_children():
		var boulder := node as FallingBoulder
		if boulder == null or not boulder.is_dangerous():
			continue
		var gap: Vector2 = who().global_position - boulder.global_position
		if gap.y > 0.0 and gap.y < 110.0 and -gap.x * side > 14.0 and -gap.x * side < 44.0:
			return true
	return false


func land(frames: int = 120) -> void:
	for i in frames:
		if who().is_on_floor():
			return
		await step()


## A hop toward column `to`, holding the jump button for `hold` frames.
func hop(to: float, hold: int = 10) -> void:
	var key: Key = KEY_D if column(to) > who().global_position.x else KEY_A
	var side: int = 1 if key == KEY_D else -1
	ctx.press_key(key)
	ctx.press_key(KEY_SPACE)
	await step(hold)
	ctx.release_key(KEY_SPACE)
	for i in 60:
		if (column(to) - who().global_position.x) * side <= 0.0 or who().is_on_floor():
			break
		await step()
	ctx.release_key(key)
	await land()


## Evie: up to the slab and under it.
func slide_under(duct_name: String, side: int) -> void:
	var duct: SlideDuct = prop(duct_name)
	await swap_to(EVIE)
	await _use_near(duct.global_position.x - side * 46.0, side, duct.is_lifted)


## Gigi: through the wall without stopping.
func dash_through(wall_name: String, side: int) -> void:
	var wall: EnergyBarrier = prop(wall_name)
	await swap_to(GIGI)
	await _use_near(wall.global_position.x - side * 44.0, side, func() -> bool: return not wall.is_solid())


## Runs to `x`, or starts where she is if she is past it, and holds her
## ability until `done`.
func _use_near(x: float, side: int, done: Callable) -> void:
	var key: Key = KEY_D if side == 1 else KEY_A
	ctx.press_key(key)
	for i in 200:
		if (who().global_position.x - x) * side >= 0.0 and who().is_on_floor():
			break
		await step()
		# Rubble in the way.
		if i > 10 and who().is_on_wall() and who().is_on_floor():
			ctx.press_key(KEY_J)
			await step(3)
			ctx.release_key(KEY_J)
			await step(12)
	for i in 4:
		ctx.press_key(KEY_L)
		await step(20)
		ctx.release_key(KEY_L)
		if done.call():
			break
		await step(10)
	ctx.release_key(key)


## Jumps off the edge at column `edge` and swings from every point named, in
## order, then lets go over the far side.
func swing(edge: float, side: int, points: Array[String], jump: int = 14, let_go: float = 24.0) -> void:
	await swap_to(LUCY)
	var key: Key = KEY_D if side == 1 else KEY_A
	var rope: GrappleAbility = who().get_node("Grapple")
	ctx.press_key(key)
	for i in 120:
		if (who().global_position.x - column(edge)) * side >= 0.0:
			break
		await step()
	ctx.press_key(KEY_SPACE)
	await step(jump)
	for point_name in points:
		var point: Vector2 = (prop(point_name) as Node2D).global_position
		for i in 60:
			ctx.press_key(KEY_L)
			await step(2)
			if rope.is_attached():
				swings += 1
				break
			ctx.release_key(KEY_L)
			await step()
			# Flew past this one.
			if who().is_on_floor():
				break
		for i in 200:
			await step()
			if not rope.is_attached() or not avalanche.is_running():
				break
			var past: float = (who().global_position.x - point.x) * side
			if past > let_go and who().velocity.x * side > 60.0 and who().velocity.y < -20.0:
				break
		ctx.release_key(KEY_L)
		await step(2)
	ctx.release_key(KEY_SPACE)
	await land()
	ctx.release_key(key)


func _done() -> void:
	leads.append(who().global_position.y - avalanche.get_rock_y())


## The whole way down. Returns whether she got out.
func go_down() -> bool:
	await land()
	await run(22.0, 16.0)
	await land()
	_done()
	await hop_across()
	_done()
	await first_cave_in()
	_done()
	await second_cave_in()
	_done()
	await third_cave_in()
	_done()
	await final_drop()
	return avalanche.has_escaped()


## Over the broken ledges and down past the lane below.
func hop_across() -> void:
	await run(19.2)
	await hop(14.0)
	await run(13.2)
	# Over the rubble, if she goes far enough.
	await hop(9.0)
	await slide_under("DuctHigh", -1)
	await run(2.5, 29.0)


func first_cave_in() -> void:
	await land()
	await run(2.0)
	await swing(4.3, 1, ["PointOne"])


func second_cave_in() -> void:
	await dash_through("WallHigh", 1)
	await run(24.0, 38.0)
	await land()
	await run(21.5, 45.0)
	await land()
	await swing(20.7, -1, ["PointTwo", "PointThree"], 14, 40.0)


func third_cave_in() -> void:
	await run(0.8, 52.0)
	await land()
	await run(4.0, 64.0)
	await land()
	await swing(4.3, 1, ["PointFour", "PointFive", "PointSix"])


func final_drop() -> void:
	await run(24.0, 70.0)
	await land()
	await dash_through("WallLow", -1)
	await run(13.0, 85.0)
	await land()
	await slide_under("DuctLow", -1)
	await run(4.0, 91.0)
	await land()
	await run(40.0)
	ctx.press_key(KEY_D)
	for i in 90:
		if avalanche.has_escaped():
			break
		await step()
	ctx.release_key(KEY_D)
