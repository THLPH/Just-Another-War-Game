class_name WarSetup
extends RefCounted
## What a war is played with: a map and a unit set. Any map works with any set.

var map := MapData.new()
var unit_set := UnitSet.new()

static func from_texts(map_text: String, unit_set_text: String) -> WarSetup:
	var setup := WarSetup.new()
	setup.map.parse(map_text)
	setup.unit_set.parse(unit_set_text)
	if setup.get_errors().is_empty():
		for team in setup.map.teams:
			setup.unit_set.equip(team, setup.map.allowed_unit_types.get(team))
	return setup

static func from_files(map_path: String, unit_set_path: String) -> WarSetup:
	return from_texts(FileAccess.get_file_as_string(map_path), FileAccess.get_file_as_string(unit_set_path))

func get_errors() -> PackedStringArray:
	return map.errors + unit_set.errors

## What's in a city when the war starts: what the map says, or else the set's usual garrison.
func get_starting_units(city: MapData.CityData) -> Dictionary[UnitType, int]:
	if city.team == null:
		return {}
	if city.units.is_empty():
		return unit_set.get_garrison(city.team, city.population, city.is_capital)
	var units: Dictionary[UnitType, int] = {}
	for id in city.units:
		# Maps can name units this set doesn't have. Its first type stands in for those
		var type := unit_set.get_type(id)
		if type == null:
			type = unit_set.types[0]
		units[type] = units.get(type, 0) + int(city.units[id])
	return units
