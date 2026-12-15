class_name UnitSet
extends DataFile
## Every unit type for one era or theme, and what each nation calls them.
## See unit_sets/README.md for the format.

const DEFAULT_SUPPLY_HOURS = 72.0

class Garrison:
	var min_population: int
	var units: Dictionary[String, float] = {}

var types: Array[UnitType] = []

var _types_by_id: Dictionary[String, UnitType] = {}
var _garrisons: Array[Garrison] = [] # Biggest cities first
var _capital_garrison: Dictionary[String, float] = {}
var _equipment: Dictionary = {}

## Null if there's no such type.
func get_type(id: String) -> UnitType:
	return _types_by_id.get(id)

## Tells a team what it can build and what it calls it. Null for no limits.
func equip(team: Team, allowed_ids: Variant) -> void:
	for type in types:
		if allowed_ids == null or type.id in allowed_ids:
			team.unit_types.append(type)
			team.unit_names[type] = _equipment.get(team.id, {}).get(type.id, type.display_name)

## Usual units for a city at the start of a war. Nations in the equipment list only start
## with what they really have, but can still build the rest.
func get_garrison(team: Team, population: int, is_capital: bool) -> Dictionary[UnitType, int]:
	var units: Dictionary[UnitType, int] = {}
	for garrison in _garrisons:
		if population >= garrison.min_population:
			_add_units(units, team, garrison.units)
			break
	if is_capital:
		_add_units(units, team, _capital_garrison)
	return units

func _add_units(units: Dictionary[UnitType, int], team: Team, counts: Dictionary[String, float]) -> void:
	for id in counts:
		var type := get_type(id)
		var has_it: bool = team.id not in _equipment or type == types[0] or type.id in _equipment[team.id]
		if has_it and type in team.unit_types:
			units[type] = units.get(type, 0) + int(counts[id])

func _read(data: Dictionary) -> void:
	for entry in get_objects(data, "unit_types"):
		_read_type(entry)
	if types.is_empty():
		errors.append("there are no unit types")
	for entry in get_objects(data, "garrisons"):
		var garrison := Garrison.new()
		garrison.min_population = int(get_field(entry, "min_population", TYPE_FLOAT, 0.0, "a garrison"))
		garrison.units = _read_counts(entry, "units", "a garrison")
		_garrisons.append(garrison)
	_garrisons.sort_custom(func(a: Garrison, b: Garrison): return a.min_population > b.min_population)
	_capital_garrison = _read_counts(data, "capital_garrison", "the file")
	_equipment = get_field(data, "equipment", TYPE_DICTIONARY, {}, "the file")
	for nation in _equipment:
		if not _equipment[nation] is Dictionary:
			errors.append("equipment, '%s': has to be a { } object" % nation)
			continue
		for id in _equipment[nation]:
			_check_id(id, "equipment, '%s'" % nation)

func _read_type(data: Dictionary) -> void:
	var type := UnitType.new()
	type.id = get_field(data, "id", TYPE_STRING, null, "a unit type")
	var where := "unit type '%s'" % type.id
	if type.id in _types_by_id:
		errors.append("there are two of %s" % where)
	type.display_name = get_field(data, "name", TYPE_STRING, type.id, where)
	type.symbol = get_field(data, "symbol", TYPE_STRING, type.display_name.left(1), where)
	type.target_class = get_field(data, "class", TYPE_STRING, null, where)
	type.grounded_class = get_field(data, "grounded_class", TYPE_STRING, type.target_class, where)
	type.max_health = _get_positive(data, "health", where)
	type.damage_per_hour = get_numbers(data, "damage_per_hour", where)
	type.attack_range_km = _get_positive(data, "attack_range_km", where)
	type.speed_kmh = _get_positive(data, "speed_kmh", where)
	type.build_hours = _get_positive(data, "build_hours", where)
	type.cost = get_amounts(data, "cost", where)
	type.upkeep_per_day = get_amounts(data, "upkeep_per_day", where)
	type.supply_hours = _get_positive(data, "supply_hours", where, DEFAULT_SUPPLY_HOURS)
	if data.has("flight"):
		var flight: Dictionary = get_field(data, "flight", TYPE_DICTIONARY, {}, where)
		type.flies = true
		type.flight_radius_km = _get_positive(flight, "radius_km", where)
		type.hours_on_station = _get_positive(flight, "hours_on_station", where)
		type.rearm_hours = _get_positive(flight, "rearm_hours", where)
	types.append(type)
	_types_by_id[type.id] = type

# Without a fallback it's required
func _get_positive(data: Dictionary, key: String, where: String, fallback: Variant = null) -> float:
	var value: float = get_field(data, key, TYPE_FLOAT, fallback, where)
	if value <= 0.0 and data.has(key):
		errors.append("%s: '%s' has to be more than 0" % [where, key])
	return value

func _read_counts(data: Dictionary, key: String, where: String) -> Dictionary[String, float]:
	var counts := get_numbers(data, key, where)
	for id in counts:
		_check_id(id, where)
	return counts

func _check_id(id: String, where: String) -> void:
	if id not in _types_by_id:
		errors.append("%s: no unit type '%s'" % [where, id])
