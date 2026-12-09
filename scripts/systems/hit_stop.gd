class_name HitStop
## Freezes the game for a split second on a solid hit so it lands with
## weight. Slows Engine.time_scale instead of pausing, and times the freeze
## in real time, so overlapping hits just extend it.

const SLOW_SCALE: float = 0.05

static var _end_msec: int = 0


static func freeze(tree: SceneTree, duration: float) -> void:
	var end_msec: int = Time.get_ticks_msec() + int(duration * 1000.0)
	var already_running: bool = _end_msec > Time.get_ticks_msec()
	_end_msec = maxi(_end_msec, end_msec)
	Engine.time_scale = SLOW_SCALE
	if already_running:
		return  # The running freeze waits for the new end time.
	# Timers can fire a hair early, so wait until the end has truly passed.
	while Time.get_ticks_msec() < _end_msec:
		var left: float = (_end_msec - Time.get_ticks_msec()) / 1000.0
		await tree.create_timer(left + 0.001, true, false, true).timeout
	Engine.time_scale = 1.0


static func is_active() -> bool:
	return Engine.time_scale < 1.0
