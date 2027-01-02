class_name WatchPilot
extends RefCounted
## Plays the Night Watch's fight with real buttons, as one sister and without
## her own answer to it: step into its light in front of a crate, get behind the
## crate, hit it while it is dizzy, and be at the other crate when it gets up.

const LEVEL: String = "res://scenes/levels/old_works.tscn"
const FLOOR: float = 208.0
const KEYS: Array[Key] = [KEY_A, KEY_D, KEY_J, KEY_L, KEY_SPACE, KEY_S, KEY_W]

var ctx: TestContext
var level: Node
var boss: NightWatch
var party: Party
var _held: Dictionary[Key, bool] = {}
var _next_hit: int = 0


func _init(context: TestContext, stage: Node) -> void:
	ctx = context
	level = stage
	boss = stage.get_node("NightWatch")
	party = stage.get_node("Party")


## The stage with sister `index` in the boss's hall at `x`. The trigger is off,
## so a test starts what it wants itself. Untouchable unless `hurtable`.
static func enter(context: TestContext, index: int, x: float, hurtable: bool = false) -> WatchPilot:
	context.tree.paused = false  # An earlier test may have ended mid-scroll.
	var pilot := WatchPilot.new(context, context.load_room(LEVEL))
	await context.physics_frames(10)
	(pilot.level.get_node("BossArena/Trigger") as Area2D).monitoring = false
	while pilot.party.members[index] != pilot.party.get_active():
		await context.tap_key(KEY_E)
		await context.physics_frames(20)
	await pilot.place(x)
	if not hurtable:
		pilot.who().get_hurtbox().make_invulnerable(1000.0)
	return pilot


func place(x: float) -> void:
	who().arrive_at(Vector2(x, FLOOR - 21.0), 0.0)
	await ctx.physics_frames(15)


func who() -> Sister:
	return party.get_active()


func lost() -> int:
	return boss.get_health().max_health - boss.get_health().health


func until(state: NightWatch.State, frames: int = 900) -> bool:
	for i in frames:
		if boss.state == state:
			return true
		await ctx.physics_frames(1)
	return false


func hold(key: Key, down: bool) -> void:
	if _held.get(key, false) == down:
		return
	_held[key] = down
	if down:
		ctx.press_key(key)
	else:
		ctx.release_key(key)


func let_go() -> void:
	for key in KEYS:
		hold(key, false)


func go_to(x: float, near: float = 4.0) -> bool:
	var off: float = x - who().global_position.x
	hold(KEY_D, off > near)
	hold(KEY_A, off < -near)
	return absf(off) <= near


## Returns true once it is beaten, false if the team is lost or time is up.
func win(frames: int = 7200) -> bool:
	var lives: Array[int] = [0]
	party.team_respawned.connect(func() -> void: lives[0] += 1)
	for i in frames:
		if boss.state == NightWatch.State.BEATEN or lives[0] > 0:
			break
		_decide(i)
		await ctx.physics_frames(1)
	let_go()
	return boss.state == NightWatch.State.BEATEN and lives[0] == 0


func _decide(now: int) -> void:
	var at: float = boss.global_position.x
	var me: float = who().global_position.x
	# The crate it will be looking at when it gets up, and its near side.
	var way: int = 1 if at < boss.hall.get_center().x else -1
	var ahead: LiftingCover = boss.crates[1 if way > 0 else 0]
	hold(KEY_J, false)
	match boss.state:
		NightWatch.State.DIZZY:
			var run: float = absf(ahead.global_position.x - me) / 140.0 + 0.1
			if boss._state_left < run:
				go_to(ahead.global_position.x)
				return
			# Beside it, and turned to it.
			var side: float = signf(me - at) if me != at else 1.0
			if absf(me - at) > 40.0:
				go_to(at + side * 36.0)
			elif absf(me - at) < 26.0:
				go_to(at + side * 34.0)
			else:
				hold(KEY_A, side > 0.0 and who().facing > 0)
				hold(KEY_D, side < 0.0 and who().facing < 0)
				if who().facing == -int(side) and now >= _next_hit:
					hold(KEY_J, true)
					_next_hit = now + 24
		NightWatch.State.SEARCH:
			# In front of the crate, for the light to find her there.
			ahead = boss.crates[1 if boss.facing > 0 else 0]
			var bait: float = ahead.global_position.x - boss.facing * 34.0
			go_to(bait if (ahead.global_position.x - at) * boss.facing > 70.0 else ahead.global_position.x)
		_:
			var best: LiftingCover = boss.crates[0]
			for crate in boss.crates:
				if crate.is_down() and absf(crate.global_position.x - me) < absf(best.global_position.x - me):
					best = crate
			go_to(best.global_position.x)
