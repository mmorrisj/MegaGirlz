class_name Progress
extends RefCounted
## Remembers which stages were cleared after the game closes (see JsonFile
## for how it is stored). Not an autoload: Main loads it once and saves after
## each clear.

const VERSION: int = 1

## Static, so the tests can point it away from the player's real progress.
static var path: String = "user://progress.json"


## Ids of the cleared stages. Ids this version doesn't know are kept, so
## saving again doesn't lose them.
static func load_cleared() -> Array[StringName]:
	var cleared: Array[StringName] = []
	var ids: Variant = JsonFile.load_dict(path).get("cleared")
	if ids is Array:
		for id: Variant in ids:
			if id is String and not cleared.has(StringName(id)):
				cleared.append(StringName(id))
	return cleared


static func save_cleared(cleared: Array[StringName]) -> Error:
	return JsonFile.save_dict(path, {"version": VERSION, "cleared": cleared})
