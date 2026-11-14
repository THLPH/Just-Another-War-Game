class_name WorldMap
extends Node2D
## The road network and who starts where. City and UnitPlacement children are part of the map.

const ROAD_COLOR = Color(0.4, 0.4, 0.4)
const ROAD_WIDTH = 3.0

## Every side on this map. Players take the first free one, the AI runs the rest.
@export var teams: Array[Team] = []
@export var km_per_pixel: float = 0.5
## What every team begins with. Also decides which commodities this map uses.
@export var starting_stock: Dictionary[Commodity, float] = {}

var cities: Array[City] = []
var unit_placements: Array[UnitPlacement] = []

# Point IDs in the graph are indexes into `cities`
var _graph := AStar2D.new()

func _ready() -> void:
	for child in get_children():
		if child is City:
			_graph.add_point(cities.size(), child.position)
			cities.append(child)
		elif child is UnitPlacement:
			unit_placements.append(child)

	for city in cities:
		for other in city.roads_to:
			_graph.connect_points(cities.find(city), cities.find(other))

func _draw() -> void:
	for city in cities:
		for other in city.roads_to:
			draw_line(city.position, other.position, ROAD_COLOR, ROAD_WIDTH)

## Shortest route by road, including both ends. Empty if there's no way through.
func find_route(from: City, to: City) -> Array[City]:
	var route: Array[City] = []
	for id in _graph.get_id_path(cities.find(from), cities.find(to)):
		route.append(cities[id])
	return route

func get_route_km(route: Array[City]) -> float:
	var length := 0.0
	for i in range(1, route.size()):
		length += get_distance_km(route[i - 1].position, route[i].position)
	return length

func get_distance_km(from: Vector2, to: Vector2) -> float:
	return from.distance_to(to) * km_per_pixel

## City by node name, or null.
func get_city(city_name: String) -> City:
	for city in cities:
		if city.name == city_name:
			return city
	return null

## City under a point, or null.
func get_city_at(point: Vector2) -> City:
	for city in cities:
		if city.contains_point(point):
			return city
	return null
