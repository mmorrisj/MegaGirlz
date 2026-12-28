class_name Progress
extends RefCounted
## Remembers which stages were cleared after the game closes, in a small JSON
## file in the player's own data folder ("user://" in Godot, outside the
## project). Not an autoload: Main loads it once and saves after each clear.
##
## Saving never stops the game: a missing or damaged file counts as no
## progress, and a failed save is only a warning.

const VERSION: int = 1

## Static, so the tests can point it away from the player's real progress.
static var path: String = "user://progress.json"


## Ids of the cleared stages. Ids this version doesn't know are kept, so
## saving again doesn't lose them.
static func load_cleared() -> Array[StringName]:
	var cleared: Array[StringName] = []
	if not FileAccess.file_exists(path):
		return cleared
	# An instance's parse() returns an error where JSON.parse_string() logs one.
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_warning("%s is damaged, starting without progress" % path)
		return cleared
	var ids: Variant = (json.data as Dictionary).get("cleared")
	if ids is Array:
		for id: Variant in ids:
			if id is String and not cleared.has(StringName(id)):
				cleared.append(StringName(id))
	return cleared


## Writes a second file first and then swaps it in, so a crash halfway
## through can't damage the progress already saved.
static func save_cleared(cleared: Array[StringName]) -> Error:
	var temp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return _failed(FileAccess.get_open_error())
	var is_written: bool = file.store_string(JSON.stringify({"version": VERSION, "cleared": cleared}, "\t"))
	file.close()
	if not is_written:
		return _failed(ERR_FILE_CANT_WRITE)
	var error: Error = DirAccess.rename_absolute(temp_path, path)
	return OK if error == OK else _failed(error)


static func _failed(error: Error) -> Error:
	push_warning("Could not save progress to %s: %s" % [path, error_string(error)])
	return error
