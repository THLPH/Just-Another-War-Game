class_name MapData
extends DataFile
## A map file, checked and ready to build. See maps/README.md for the format.

class CityData:
	var id: String
	var display_name: String
	var position: Vector2
	var is_capital: bool
	var population: int
	var team: Team ## Null for neutral
	var output_per_day: Dictionary[Commodity, float] = {}
	var units: Dictionary[String, float] = {} ## By unit type ID. Empty for the unit set's usual garrison

class RoadData:
	var from_id: String
	var to_id: String
	var is_ferry: bool

var km_per_unit: float
var cities_to_win: float
var starting_stock: Dictionary[Commodity, float] = {}
var teams: Array[Team] = []
var allowed_unit_types: Dictionary[Team, Array] = {} ## Only for teams with a limit
var land: Dictionary[Team, Array] = {} ## Outlines (PackedVector2Array) per team
var scenery: Array[PackedVector2Array] = []
var cities: Array[CityData] = []
var roads: Array[RoadData] = []

var _teams_by_id: Dictionary[String, Team] = {}
var _city_ids: Dictionary[String, bool] = {}

func _read(data: Dictionary) -> void:
	km_per_unit = get_field(data, "km_per_unit", TYPE_FLOAT, 1.0, "the file")
	cities_to_win = get_field(data, "cities_to_win", TYPE_FLOAT, 1.0, "the file")
	if km_per_unit <= 0.0:
		errors.append("km_per_unit has to be more than 0")
	starting_stock = get_amounts(data, "starting_stock", "the file")
	for nation in get_objects(data, "nations"):
		_read_nation(nation)
	for city in get_objects(data, "cities"):
		_read_city(city)
	for road in get_field(data, "roads", TYPE_ARRAY, [], "the file"):
		_read_road(road)
	for outline in get_field(data, "scenery", TYPE_ARRAY, [], "the file"):
		scenery.append(_read_outline(outline, "scenery"))
	if cities.is_empty():
		errors.append("there are no cities")

func _read_nation(data: Dictionary) -> void:
	var team := Team.new()
	team.id = get_field(data, "id", TYPE_STRING, null, "a nation")
	var where := "nation '%s'" % team.id
	team.display_name = get_field(data, "name", TYPE_STRING, team.id, where)
	team.color = Color.from_string(get_field(data, "color", TYPE_STRING, "", where), Color.WHITE)
	if team.id in _teams_by_id:
		errors.append("there are two of %s" % where)

	if data.has("unit_types"):
		allowed_unit_types[team] = get_field(data, "unit_types", TYPE_ARRAY, [], where)

	teams.append(team)
	_teams_by_id[team.id] = team
	land[team] = []
	for outline in get_field(data, "land", TYPE_ARRAY, [], where):
		land[team].append(_read_outline(outline, where))

func _read_city(data: Dictionary) -> void:
	var city := CityData.new()
	city.id = get_field(data, "id", TYPE_STRING, null, "a city")
	var where := "city '%s'" % city.id
	if RegEx.create_from_string("^[a-z0-9_]+$").search(city.id) == null:
		errors.append("%s: IDs can only have a-z, 0-9 and _" % where)
	if city.id in _city_ids:
		errors.append("there are two of %s" % where)
	city.display_name = get_field(data, "name", TYPE_STRING, city.id, where)
	city.position = Vector2(get_field(data, "x", TYPE_FLOAT, null, where), get_field(data, "y", TYPE_FLOAT, null, where))
	city.is_capital = get_field(data, "capital", TYPE_BOOL, false, where)
	city.population = int(get_field(data, "population", TYPE_FLOAT, 0.0, where))
	city.output_per_day = get_amounts(data, "output", where)
	if data.has("nation"):
		city.team = _teams_by_id.get(data["nation"])
		if city.team == null:
			errors.append("%s: no nation '%s'" % [where, data["nation"]])

	city.units = get_numbers(data, "units", where)
	if city.team == null and not city.units.is_empty():
		errors.append("%s: neutral cities can't have units" % where)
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

func _read_outline(data: Variant, where: String) -> PackedVector2Array:
	var outline := PackedVector2Array()
	if not data is Array or data.size() < 6 or data.size() % 2 != 0 \
			or not data.all(func(number: Variant): return number is float):
		errors.append("%s: an outline has to be at least 3 points, as [x, y, x, y, x, y]" % where)
		return outline
	for i in range(0, data.size(), 2):
		outline.append(Vector2(data[i], data[i + 1]))
	return outline
