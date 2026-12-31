class_name SkyPilot
extends RefCounted
## Plays Neon City's sky run with real key presses, the way a player who knows
## it would: runs right, jumps at each edge, and brings on the sister each place
## needs.

const LEVEL: String = "res://scenes/levels/neon_city.tscn"

const GIGI: int = 0
const EVIE: int = 1
const LUCY: int = 2

var ctx: TestContext
var level: Node
var party: Party
## The least time in hand while the screen moved, in seconds.
var least_spare: float = INF
## How far past a crane Lucy lets go of it.
var let_go: float = 30.0
## Whether she uses her second jump after the last one.
var jump_after_swing: bool = false


## Loads the city with a sister on stage in front of leg 1 or 2. `swaps` picks
## her: 0 Gigi, 1 Evie, 2 Lucy.
static func enter(test: TestContext, leg: int, swaps: int = 0) -> SkyPilot:
	var pilot := SkyPilot.new()
	pilot.ctx = test
	pilot.level = test.load_room(LEVEL)
	pilot.party = pilot.level.get_node("Party")
	await test.physics_frames(30)
	for i in swaps:
		await test.tap_key(KEY_E)
		await test.physics_frames(20)
	var post: RepairPost = pilot.level.get_node("RepairPostSky" if leg == 1 else "RepairPostBarge")
	pilot.who().global_position = post.get_respawn_position()
	await test.physics_frames(15)
	return pilot


func who() -> Sister:
	return party.get_active()


func leg(number: int) -> SkyRun:
	return level.get_node("SkyRun%d" % number)


## Holds right until she is past `x` or `seconds` are over. Jumps at edges
## unless told not to. `wait` holds her at each edge first, in seconds.
func run_to(x: float, seconds: float, jumps: bool = true, wait: float = 0.0) -> bool:
	var run: SkyRun = null
	var jump_left: int = 0
	var waited: float = 0.0
	ctx.press_key(KEY_D)
	for i in int(seconds * 60.0):
		await ctx.physics_frames(1)
		var sister: Sister = who()
		if sister.global_position.x > x and sister.is_on_floor():
			break
		for number in [1, 2]:
			if leg(number).is_running():
				run = leg(number)
				if run.get_elapsed() > run.start_delay:
					least_spare = minf(least_spare, run.get_spare_time())
		if jump_left > 0:
			jump_left -= 1
			if jump_left == 0:
				ctx.release_key(KEY_SPACE)
		elif jumps and sister.is_on_floor() and not _has_floor(sister.global_position + Vector2(8, 0)):
			if waited < wait:
				ctx.release_key(KEY_D)
				waited += 1.0 / 60.0
				continue
			waited = 0.0
			ctx.press_key(KEY_D)
			ctx.press_key(KEY_SPACE)
			jump_left = 26
	ctx.release_key(KEY_SPACE)
	ctx.release_key(KEY_D)
	return who().global_position.x > x


func _has_floor(from: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 60), 1)  # world
	return not (level as Node2D).get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func prop(number: int, name: String) -> Node:
	return leg(number).get_vehicles().get_node(name)


func swap_to(index: int) -> void:
	for i in 6:
		if party.members[index] == who():
			return
		await ctx.tap_key(KEY_E)
		await _step(8)


## One frame at a time, keeping track of the time in hand.
func _step(frames: int = 1) -> void:
	for i in frames:
		await ctx.physics_frames(1)
		for number in [1, 2]:
			var run: SkyRun = leg(number)
			if run.is_running() and run.get_elapsed() > run.start_delay:
				least_spare = minf(least_spare, run.get_spare_time())


## Crosses the whole leg from in front of it. `wait` holds her at each edge.
## Gives up if she misses.
func cross(number: int, wait: float = 0.0) -> bool:
	var steps: Array[Callable] = []
	if number == 1:
		steps = [
			run_to.bind(3385.0, 25.0, true, wait),
			slide_under.bind(1, "FlyingTruck2/Billboard"),
			swing.bind(1, 3582.0, ["Crane"] as Array[String], let_go),
			dash_through.bind(1, "FlyingTruck3/Barrier"),
		]
	else:
		steps = [
			run_to.bind(4672.0, 25.0, true, wait),
			light_the_signs,
			run_to.bind(5053.0, 25.0, true, wait),
			swing.bind(2, 5145.0, ["Crane1", "Crane2"] as Array[String], let_go),
			dash_through.bind(2, "FlyingTruck1/Barrier"),
		]
	for step in steps:
		await step.call()
		if not leg(number).is_running():
			return false
	return await run_to(leg(number).finish_x, 15.0, true, wait)


## Evie: up to the billboard and under it.
func slide_under(number: int, name: String) -> void:
	var duct: SlideDuct = prop(number, name)
	await swap_to(EVIE)
	await _use_near(duct.global_position.x - 46.0, func() -> bool: return not is_instance_valid(duct) or duct.is_lifted())


## Gigi: through the barrier without stopping.
func dash_through(number: int, name: String) -> void:
	var wall: EnergyBarrier = prop(number, name)
	await swap_to(GIGI)
	await _use_near(wall.global_position.x - 44.0, func() -> bool: return not is_instance_valid(wall) or not wall.is_solid())


func _use_near(x: float, done: Callable) -> void:
	ctx.press_key(KEY_D)
	for i in 200:
		if who().global_position.x >= x and who().is_on_floor():
			break
		await _step()
	for i in 4:
		ctx.press_key(KEY_L)
		await _step(20)
		ctx.release_key(KEY_L)
		if done.call():
			break
		await _step(10)
	ctx.release_key(KEY_D)


## Evie: stars thrown up at an angle from the car until one hits.
func light_the_signs(from: float = 4684.0) -> void:
	var star: StarSwitch = prop(2, "Switch")
	# A miss makes the vehicles, and the switch, anew.
	var is_done := func() -> bool: return not is_instance_valid(star) or star.is_on()
	await swap_to(EVIE)
	ctx.press_key(KEY_D)
	for i in 60:
		if who().global_position.x >= from:
			break
		await _step()
	ctx.press_key(KEY_W)
	for i in 5:
		if is_done.call():
			break
		# Straight up from the front of the car, and she stays on it.
		if who().global_position.x > 4735.0:
			ctx.release_key(KEY_D)
		await ctx.tap_key(KEY_J)
		for j in 26:
			if is_done.call():
				break
			await _step()
	ctx.release_key(KEY_W)
	ctx.release_key(KEY_D)


## Lucy: jumps off the edge at `edge` and swings from every point named, in
## order, letting go `past` px past each.
func swing(number: int, edge: float, cranes: Array[String], past: float) -> bool:
	await swap_to(LUCY)
	var rope: GrappleAbility = who().get_node("Grapple")
	ctx.press_key(KEY_D)
	for i in 200:
		if who().global_position.x >= edge - 6.0:
			break
		await _step()
	ctx.press_key(KEY_SPACE)
	await _step(16)
	var caught: int = 0
	for crane_name in cranes:
		if not leg(number).is_running():
			break
		var point: GrapplePoint = prop(number, crane_name + "/Point")
		# Pressing before it glows could catch the last one again.
		for i in 60:
			if not is_instance_valid(point) or point.is_highlighted():
				break
			await _step()
		if not is_instance_valid(point):
			break
		var x: float = point.global_position.x
		ctx.press_key(KEY_L)
		await _step(2)
		if rope.is_attached():
			caught += 1
		for i in 200:
			await _step()
			if not rope.is_attached():
				break
			if who().global_position.x - x > past and who().velocity.x > 60.0 and who().velocity.y < -20.0:
				break
		ctx.release_key(KEY_L)
		await _step(2)
	ctx.release_key(KEY_SPACE)
	if jump_after_swing:
		await _step(4)
		await ctx.tap_key(KEY_SPACE, 20)
	for i in 120:
		if who().is_on_floor():
			break
		await _step()
	ctx.release_key(KEY_D)
	return caught == cranes.size()
