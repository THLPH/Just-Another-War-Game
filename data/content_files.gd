class_name ContentFiles
## Finds maps and unit sets: the ones that come with the game and the player's own.

const MAPS = "maps"
const UNIT_SETS = "unit_sets"
const DEFAULT_MAP = "res://maps/europe.json"
const DEFAULT_UNIT_SET = "res://unit_sets/modern.json"

static func list(kind: String) -> Array[String]:
	var paths: Array[String] = []
	for root in ["res://", "user://"]:
		var folder: String = root + kind
		if DirAccess.dir_exists_absolute(folder):
			for file_name in DirAccess.get_files_at(folder):
				if file_name.get_extension() == "json":
					paths.append(folder.path_join(file_name))
	return paths
