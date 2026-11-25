class_name MapData
extends RefCounted
## A map file, checked and ready to build. See maps/README.md for the format.

const FORMAT_VERSION = 1

class CityData:
	var id: String
	var display_name: String
	var position: Vector2
	var is_capital: bool
	var population: int
	var team: Team ## Null for neutral
	var output_per_day: Dictionary[Commodity, float] = {}
	var units: Dictionary[UnitType, int] = {}

class RoadData:
	var from_id: String
	var to_id: String
	var is_ferry: bool

## What's wrong with the file. Don't use the map unless this is empty.
var errors := PackedStringArray()
## The original file, for saves and for players who join.
var text: String

var display_name: String
var km_per_unit: float
var cities_to_win: float
var starting_stock: Dictionary[Commodity, float] = {}
var teams: Array[Team] = []
var land: Dictionary[Team, Array] = {} ## Outlines (PackedVector2Array) per team
var scenery: Array[PackedVector2Array] = []
var cities: Array[CityData] = []
var roads: Array[RoadData] = []

var _teams_by_id: Dictionary[String, Team] = {}
var _city_ids: Dictionary[String, bool] = {}

static func parse(map_text: String) -> MapData:
	var map := MapData.new()
	map.text = map_text
	var json := JSON.new()
	if json.parse(map_text) != OK:
		map.errors.append("line %d: %s" % [json.get_error_line(), json.get_error_message()])
	elif not json.data is Dictionary:
		map.errors.append("the file has to be one { } object")
	else:
		map._read(json.data)
	return map

func _read(data: Dictionary) -> void:
	if int(_get_field(data, "format", TYPE_FLOAT, 0.0, "the map")) != FORMAT_VERSION:
		errors.append("format has to be %d" % FORMAT_VERSION)
		return
	display_name = _get_field(data, "name", TYPE_STRING, null, "the map")
	km_per_unit = _get_field(data, "km_per_unit", TYPE_FLOAT, 1.0, "the map")
	cities_to_win = _get_field(data, "cities_to_win", TYPE_FLOAT, 1.0, "the map")
	if km_per_unit <= 0.0:
		errors.append("km_per_unit has to be more than 0")
	starting_stock = _read_amounts(_get_field(data, "starting_stock", TYPE_DICTIONARY, {}, "the map"), "starting_stock")
	for nation in _get_objects(data, "nations"):
		_read_nation(nation)
	for city in _get_objects(data, "cities"):
		_read_city(city)
	for road in _get_field(data, "roads", TYPE_ARRAY, [], "the map"):
		_read_road(road)
	for outline in _get_field(data, "scenery", TYPE_ARRAY, [], "the map"):
		scenery.append(_read_outline(outline, "scenery"))
	if cities.is_empty():
		errors.append("there are no cities")

func _read_nation(data: Dictionary) -> void:
	var team := Team.new()
	team.id = _get_field(data, "id", TYPE_STRING, null, "a nation")
	var where := "nation '%s'" % team.id
	team.display_name = _get_field(data, "name", TYPE_STRING, team.id, where)
	team.color = Color.from_string(_get_field(data, "color", TYPE_STRING, "", where), Color.WHITE)
	if team.id in _teams_by_id:
		errors.append("there are two of %s" % where)

	if data.has("unit_types"):
		for id in _get_field(data, "unit_types", TYPE_ARRAY, [], where):
			var type := Catalog.get_unit_type(str(id))
			if type == null:
				errors.append("%s: no unit type '%s'" % [where, id])
			else:
				team.unit_types.append(type)
	else:
		team.unit_types = Catalog.get_all_unit_types()

	teams.append(team)
	_teams_by_id[team.id] = team
	land[team] = []
	for outline in _get_field(data, "land", TYPE_ARRAY, [], where):
		land[team].append(_read_outline(outline, where))

func _read_city(data: Dictionary) -> void:
	var city := CityData.new()
	city.id = _get_field(data, "id", TYPE_STRING, null, "a city")
	var where := "city '%s'" % city.id
	if RegEx.create_from_string("^[a-z0-9_]+$").search(city.id) == null:
		errors.append("%s: IDs can only have a-z, 0-9 and _" % where)
	if city.id in _city_ids:
		errors.append("there are two of %s" % where)
	city.display_name = _get_field(data, "name", TYPE_STRING, city.id, where)
	city.position = Vector2(_get_field(data, "x", TYPE_FLOAT, null, where), _get_field(data, "y", TYPE_FLOAT, null, where))
	city.is_capital = _get_field(data, "capital", TYPE_BOOL, false, where)
	city.population = int(_get_field(data, "population", TYPE_FLOAT, 0.0, where))
	city.output_per_day = _read_amounts(_get_field(data, "output", TYPE_DICTIONARY, {}, where), where)
	if data.has("nation"):
		city.team = _teams_by_id.get(data["nation"])
		if city.team == null:
			errors.append("%s: no nation '%s'" % [where, data["nation"]])

	var units: Dictionary = _get_field(data, "units", TYPE_DICTIONARY, {}, where)
	if city.team == null and not units.is_empty():
		errors.append("%s: neutral cities can't have units" % where)
	for id in units:
		var type := Catalog.get_unit_type(id)
		if type == null:
			errors.append("%s: no unit type '%s'" % [where, id])
		else:
			city.units[type] = int(units[id])
	cities.append(city)
	_city_ids[city.id] = true

func _read_road(data: Variant) -> void:
	if not (data is Array and data.size() in [2, 3]):
		errors.append("road %s: has to look like [\"city\", \"city\"]" % str(data))
		return
	for id in data.slice(0, 2):
		if str(id) not in _city_ids:
			errors.append("road %s: no city '%s'" % [str(data), id])
	if str(data[0]) == str(data[1]):
		errors.append("road %s: goes nowhere" % str(data))
	var road := RoadData.new()
	road.from_id = str(data[0])
	road.to_id = str(data[1])
	road.is_ferry = data.size() == 3 and str(data[2]) == "ferry"
	roads.append(road)

func _read_amounts(by_id: Dictionary, where: String) -> Dictionary[Commodity, float]:
	for id in by_id:
		if Catalog.get_commodity(id) == null:
			errors.append("%s: no commodity '%s'" % [where, id])
	return Catalog.to_amounts(by_id)

func _read_outline(data: Variant, where: String) -> PackedVector2Array:
	var outline := PackedVector2Array()
	if not data is Array or data.size() < 6 or data.size() % 2 != 0 \
			or not data.all(func(number: Variant): return number is float):
		errors.append("%s: an outline has to be at least 3 points, as [x, y, x, y, x, y]" % where)
		return outline
	for i in range(0, data.size(), 2):
		outline.append(Vector2(data[i], data[i + 1]))
	return outline

func _get_objects(data: Dictionary, key: String) -> Array:
	return _get_field(data, key, TYPE_ARRAY, [], "the map").filter(func(entry: Variant):
		if not entry is Dictionary:
			errors.append("%s: every entry has to be a { } object" % key)
		return entry is Dictionary)

# A null fallback means it's required
func _get_field(data: Dictionary, key: String, type: int, fallback: Variant, where: String) -> Variant:
	if data.has(key) and typeof(data[key]) == type:
		return data[key]
	if data.has(key) or fallback == null:
		errors.append("%s: '%s' is missing or not a %s" % [where, key, type_string(type)])
	return type_convert(fallback, type)
