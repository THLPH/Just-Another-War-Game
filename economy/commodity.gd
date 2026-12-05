class_name Commodity
extends Resource
## Something nations earn and spend. To add one (fuel, electronics...), put a new .tres made
## from this in economy/commodities/, then use it in maps and unit sets. Its ID is the file name.

const FOLDER = "res://economy/commodities"

@export var display_name: String = ""

## Null if there's no such commodity.
static func find(id: String) -> Commodity:
	var path := "%s/%s.tres" % [FOLDER, id]
	# IDs can come from maps and other players, so never let one point outside the folder
	return load(path) if id.is_valid_filename() and ResourceLoader.exists(path) else null

## {id: amount} to {commodity: amount}. Unknown ones are left out.
static func to_amounts(by_id: Dictionary) -> Dictionary[Commodity, float]:
	var amounts: Dictionary[Commodity, float] = {}
	for id in by_id:
		var commodity := find(id)
		if commodity != null:
			amounts[commodity] = float(by_id[id])
	return amounts

static func from_amounts(amounts: Dictionary) -> Dictionary:
	var by_id := {}
	for commodity: Commodity in amounts:
		by_id[commodity.get_id()] = amounts[commodity]
	return by_id

func get_id() -> String:
	return resource_path.get_file().get_basename()
