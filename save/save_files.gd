class_name SaveFiles
## Reads and writes saved wars on disk. One file per war.

const FOLDER = "user://saves"
const EXTENSION = "war"
## Bump this when old saves can't be loaded anymore.
const FORMAT_VERSION = 3

static func make_new_path() -> String:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	return "%s/%s_%d.%s" % [FOLDER, stamp, Time.get_ticks_msec(), EXTENSION]

## Newest first.
static func list() -> Array[String]:
	var paths: Array[String] = []
	for file_name in DirAccess.get_files_at(FOLDER) if DirAccess.dir_exists_absolute(FOLDER) else PackedStringArray():
		if file_name.get_extension() == EXTENSION:
			paths.append(FOLDER.path_join(file_name))
	paths.sort_custom(func(a: String, b: String):
		return FileAccess.get_modified_time(a) > FileAccess.get_modified_time(b))
	return paths

static func write(path: String, state: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	# Write next to the old save first, so a crash halfway can't ruin it
	var temporary_path := path + ".tmp"
	var file := FileAccess.open_compressed(temporary_path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var({"version": FORMAT_VERSION, "state": state})
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary_path, path)

## Empty if the save is broken or from an incompatible version.
static func read(path: String) -> Dictionary:
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return {}
	var content = file.get_var()
	if content is Dictionary and content.get("version") == FORMAT_VERSION:
		return content["state"]
	return {}

## The map and units a saved war is played with.
static func read_setup(path: String) -> WarSetup:
	var state := read(path)
	return WarSetup.from_texts(state["map"], state["unit_set"])
