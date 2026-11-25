class_name Catalog
## Finds unit types and commodities by ID, which is just their file name.
## Maps, saves and network messages use IDs, so new files work everywhere right away.

const UNIT_TYPES = "res://units/types"
const COMMODITIES = "res://economy/commodities"

## Null if there's no such unit type.
static func get_unit_type(id: String) -> UnitType:
	return _load(UNIT_TYPES, id) as UnitType

## Null if there's no such commodity.
static func get_commodity(id: String) -> Commodity:
	return _load(COMMODITIES, id) as Commodity

static func get_all_unit_types() -> Array[UnitType]:
	var types: Array[UnitType] = []
	for file_name in ResourceLoader.list_directory(UNIT_TYPES):
		if file_name.get_extension() == "tres":
			types.append(get_unit_type(file_name.get_basename()))
	return types

static func get_id(resource: Resource) -> String:
	return resource.resource_path.get_file().get_basename()

## {id: amount} to {commodity: amount}. Unknown ones are left out.
static func to_amounts(by_id: Dictionary) -> Dictionary[Commodity, float]:
	var amounts: Dictionary[Commodity, float] = {}
	for id in by_id:
		var commodity := get_commodity(id)
		if commodity != null:
			amounts[commodity] = float(by_id[id])
	return amounts

static func from_amounts(amounts: Dictionary) -> Dictionary:
	var by_id := {}
	for commodity in amounts:
		by_id[get_id(commodity)] = amounts[commodity]
	return by_id

static func _load(folder: String, id: String) -> Resource:
	var path := "%s/%s.tres" % [folder, id]
	# IDs can come from maps and other players, so never let one point outside the folder
	return load(path) if id.is_valid_filename() and ResourceLoader.exists(path) else null
