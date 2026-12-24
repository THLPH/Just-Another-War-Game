class_name WorldMap
extends Node2D
## The map being played: builds the cities, land and roads from its MapData.
## The same on every machine, so everything can be found by ID.

const SCENERY_COLOR = Color(0.45, 0.47, 0.45)

@export var city_scene: PackedScene
@export var land_layer: Node2D
@export var city_layer: Node2D

var setup: WarSetup
var data: MapData:
	get:
		return setup.map
var unit_set: UnitSet:
	get:
		return setup.unit_set
var teams: Array[Team] = []
var cities: Array[City] = []

var _teams_by_id: Dictionary[String, Team] = {}
var _cities_by_id: Dictionary[String, City] = {}

func _ready() -> void:
	setup = Network.war_setup
	teams = data.teams
	for team in teams:
		_teams_by_id[team.id] = team
	for city_data in data.cities:
		_add_city(city_data)
	for road in data.roads:
		get_city(road.from_id).neighbors.append(get_city(road.to_id))
		get_city(road.to_id).neighbors.append(get_city(road.from_id))
	_add_land()

## Null if there's no such city.
func get_city(id: String) -> City:
	return _cities_by_id.get(id)

## Null if there's no such team, which is also how neutral is written down.
func get_team(id: String) -> Team:
	return _teams_by_id.get(id)

## City under a point, or null.
func get_city_at(point: Vector2) -> City:
	for city in cities:
		if city.contains_point(point):
			return city
	return null

func get_team_cities(team: Team) -> Array[City]:
	return cities.filter(func(city: City): return city.owner_team == team)

## Everyone with a city one road away from one of this team's.
func get_neighboring_teams(team: Team) -> Array[Team]:
	var neighbors: Array[Team] = []
	for city in get_team_cities(team):
		for neighbor in city.neighbors:
			if neighbor.owner_team != null and neighbor.owner_team != team and neighbor.owner_team not in neighbors:
				neighbors.append(neighbor.owner_team)
	return neighbors

func get_capital(team: Team) -> City:
	var homeland := cities.filter(func(city: City): return city.homeland_team == team)
	for city in homeland:
		if city.is_capital:
			return city
	return null if homeland.is_empty() else homeland[0]

func get_distance_km(from: Vector2, to: Vector2) -> float:
	return from.distance_to(to) * data.km_per_unit

func get_bounds() -> Rect2:
	var bounds := Rect2(cities[0].position, Vector2.ZERO)
	for city in cities:
		bounds = bounds.expand(city.position)
	return bounds

func _add_city(city_data: MapData.CityData) -> void:
	var city: City = city_scene.instantiate()
	city.setup(city_data, self)
	city_layer.add_child(city)
	cities.append(city)
	_cities_by_id[city_data.id] = city

func _add_land() -> void:
	land_layer.add_child(Land.new(data.scenery, SCENERY_COLOR))
	for team in teams:
		var homeland := cities.filter(func(city: City): return city.homeland_team == team)
		var regions := RegionBuilder.split(data.land[team], homeland)
		for city in regions:
			city.region = Land.new(regions[city], team.color)
			land_layer.add_child(city.region)
