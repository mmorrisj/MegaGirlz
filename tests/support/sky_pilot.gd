class_name SkyPilot
extends RefCounted
## Plays Neon City's sky run with real key presses: runs right and jumps at
## each edge.

const LEVEL: String = "res://scenes/levels/neon_city.tscn"

var ctx: TestContext
var level: Node
var party: Party
## The least time in hand while the screen moved, in seconds.
var least_spare: float = INF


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
