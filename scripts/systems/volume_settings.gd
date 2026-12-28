class_name VolumeSettings
extends RefCounted
## The music and sound volume, from 0 (silent) to MAX_LEVEL, remembered after
## the game closes. Each is an audio bus: a mixer channel that players send
## their sound to (default_bus_layout.tres lists them). Turning a bus down
## leaves each sound's own volume_db alone, so the mix stays the same.

const MUSIC: StringName = &"Music"
const SFX: StringName = &"Sfx"
const MAX_LEVEL: int = 10

## Static, so the tests can point it away from the player's real settings.
static var path: String = "user://settings.json"

static var _levels: Dictionary[StringName, int] = {MUSIC: MAX_LEVEL, SFX: MAX_LEVEL}


static func get_level(bus: StringName) -> int:
	return _levels[bus]


static func set_level(bus: StringName, level: int) -> void:
	_levels[bus] = clampi(level, 0, MAX_LEVEL)
	var index: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, _levels[bus] == 0)
	if _levels[bus] > 0:
		# Squared, because loudness isn't heard in a straight line: this way
		# each step sounds like about the same change.
		AudioServer.set_bus_volume_db(index, linear_to_db(pow(float(_levels[bus]) / MAX_LEVEL, 2.0)))


## Applies the saved levels; anything missing or damaged is full volume.
static func load_saved() -> void:
	var saved: Dictionary = JsonFile.load_dict(path)
	for bus: StringName in _levels:
		var level: Variant = saved.get(_key(bus))
		set_level(bus, roundi(level) if level is float else MAX_LEVEL)


static func save() -> Error:
	var data: Dictionary = {}
	for bus: StringName in _levels:
		data[_key(bus)] = _levels[bus]
	return JsonFile.save_dict(path, data)


static func _key(bus: StringName) -> String:
	return "%s_volume" % bus.to_lower()
