class_name JsonFile
extends RefCounted
## Reads and writes the small JSON files the game keeps in the player's own
## data folder ("user://" in Godot, outside the project): see Progress and
## VolumeSettings. Problems never stop the game, they are only warnings.


## The file's contents. A missing or damaged file is an empty Dictionary.
static func load_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	# An instance's parse() returns an error where JSON.parse_string() logs one.
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_warning("%s is damaged, starting without it" % path)
		return {}
	return json.data


## Writes a second file first and then swaps it in, so a crash halfway
## through can't damage what was already saved.
static func save_dict(path: String, data: Dictionary) -> Error:
	var temp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return _failed(path, FileAccess.get_open_error())
	var is_written: bool = file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if not is_written:
		return _failed(path, ERR_FILE_CANT_WRITE)
	var error: Error = DirAccess.rename_absolute(temp_path, path)
	return OK if error == OK else _failed(path, error)


static func _failed(path: String, error: Error) -> Error:
	push_warning("Could not save %s: %s" % [path, error_string(error)])
	return error
