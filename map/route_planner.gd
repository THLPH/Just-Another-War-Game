class_name RoutePlanner
extends Node
## Finds the way by road. Other nations are closed to a team, unless they're at war, allied
## or in a truce with it.

@export var world_map: WorldMap
@export var diplomacy: Diplomacy

# Point IDs in the graph are indexes into world_map.cities
var _graph := AStar2D.new()
var _ids: Dictionary[City, int] = {}
# Which team the graph's closed cities are set up for. The AI plans many routes in a row
# for the same team, so this saves a lot of work
var _prepared_team: Team

func _ready() -> void:
	for city in world_map.cities:
		_ids[city] = _ids.size()
		_graph.add_point(_ids[city], city.position)
		city.owner_changed.connect(func(_city: City): _prepared_team = null)
	for road in world_map.data.roads:
		_graph.connect_points(_ids[world_map.get_city(road.from_id)], _ids[world_map.get_city(road.to_id)])
	diplomacy.changed.connect(func(): _prepared_team = null)

func can_enter(team: Team, city: City) -> bool:
	return city.owner_team == null or diplomacy.has_passage(team, city.owner_team) or is_hostile(team, city)

func is_hostile(team: Team, city: City) -> bool:
	return diplomacy.is_at_war(team, city.owner_team)

## Own cities and those of allies.
func is_friendly(team: Team, city: City) -> bool:
	return city.owner_team == team or diplomacy.is_allied(team, city.owner_team)

## Shortest route, including both ends. Empty if there's no way through.
func find_route(team: Team, from: City, to: City) -> Array[City]:
	_prepare(team)
	# A unit can end up in a closed city if it changed hands on the way. It can still leave
	var was_closed := _graph.is_point_disabled(_ids[from])
	_graph.set_point_disabled(_ids[from], false)
	var route: Array[City] = []
	if not _graph.is_point_disabled(_ids[to]):
		for id in _graph.get_id_path(_ids[from], _ids[to]):
			route.append(world_map.cities[id])
	_graph.set_point_disabled(_ids[from], was_closed)
	return route

func get_route_km(route: Array[City]) -> float:
	var length := 0.0
	for i in range(1, route.size()):
		length += world_map.get_distance_km(route[i - 1].position, route[i].position)
	return length

func _prepare(team: Team) -> void:
	if _prepared_team != team:
		_prepared_team = team
		for city in world_map.cities:
			_graph.set_point_disabled(_ids[city], not can_enter(team, city))
