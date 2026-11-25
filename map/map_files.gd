class_name MapFiles
## Finds maps on disk: the ones that come with the game and the player's own.

const FOLDERS = ["res://maps", "user://maps"]
const DEFAULT = "res://maps/europe.json"

static func list() -> Array[String]:
	var paths: Array[String] = []
	for folder in FOLDERS:
		if DirAccess.dir_exists_absolute(folder):
			for file_name in DirAccess.get_files_at(folder):
				if file_name.get_extension() == "json":
					paths.append(folder.path_join(file_name))
	return paths

static func read(path: String) -> MapData:
	return MapData.parse(FileAccess.get_file_as_string(path))
