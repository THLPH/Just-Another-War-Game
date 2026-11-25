class_name UnitMovement
extends Node
## Walks its body along the roads, one city at a time.
## Everyone walks along on their own screen, but only the host decides when a unit arrives
## and its updates always win.

signal arrived(city: City) ## Host only

## The last city we were in.
var current_city: City
## The city we're walking to, or null when parked.
var next_city: City
## How far we are between the two. The position follows from this, not the other way
## around: at 1x a unit moves too little per tick for map coordinates to keep up with.
var road_km: float = 0.0
## Set by combat while an enemy is in the way. We keep our orders and wait.
var is_blocked: bool = false

# These three (and is_blocked) are what goes over the network. The road comes last, it completes the picture
var current_city_name: String:
	get:
		return current_city.name
	set(value):
		current_city = _world_map.get_city(value)
var next_city_name: String:
	get:
		return next_city.name if next_city else &""
	set(value):
		next_city = _world_map.get_city(value)
var synced_road_km: float:
	get:
		return road_km
	set(value):
		road_km = value
		_update_position()

var _body: Unit
var _world_map: WorldMap
var _routes: RoutePlanner
var _route: Array[City] = []

func setup(body: Unit, world_map: WorldMap, routes: RoutePlanner, clock: GameClock, start_city: City) -> void:
	_body = body
	_world_map = world_map
	_routes = routes
	current_city = start_city
	_update_position()
	clock.advanced.connect(_walk)

func is_moving() -> bool:
	return next_city != null

func get_heading() -> Vector2:
	if not is_moving():
		return Vector2.ZERO
	return current_city.position.direction_to(next_city.position)

func get_hours_to_next_city() -> float:
	return (_get_road_length() - road_km) / _body.type.speed_kmh if is_moving() else 0.0

func order_to(destination: City) -> void:
	# Mid-road, plan from the city we're heading to so we never leave the road
	var route := _routes.find_route(_body.team, next_city if is_moving() else current_city, destination)
	if route.is_empty():
		return
	route.pop_front() # Where we're planning from
	_route = route

	if not is_moving():
		if not _route.is_empty():
			next_city = _route.pop_front()
	elif not _route.is_empty() and _route[0] == current_city:
		# The new route comes straight back down this road, so turn around now
		road_km = _get_road_length() - road_km
		current_city = next_city
		next_city = _route.pop_front()

func save_state() -> Dictionary:
	return {
		"current_city": current_city_name,
		"next_city": next_city_name,
		"road_km": road_km,
		"route": PackedStringArray(_route.map(func(city: City): return city.name)),
	}

func load_state(state: Dictionary) -> void:
	current_city_name = state["current_city"]
	next_city_name = state["next_city"]
	road_km = state["road_km"]
	_route.assign(Array(state["route"]).map(_world_map.get_city))
	_update_position()

func _walk(hours: float) -> void:
	if not is_moving() or is_blocked:
		return
	road_km += _body.type.speed_kmh * hours
	if not is_multiplayer_authority():
		road_km = minf(road_km, _get_road_length()) # Wait for the host to say what's next
	while is_multiplayer_authority() and is_moving() and road_km >= _get_road_length():
		road_km -= _get_road_length()
		current_city = next_city
		next_city = null if _route.is_empty() else _route.pop_front()
		arrived.emit(current_city)
	if not is_moving():
		road_km = 0.0
	_update_position()

func _get_road_length() -> float:
	return _world_map.get_distance_km(current_city.position, next_city.position)

func _update_position() -> void:
	if is_moving():
		_body.position = current_city.position.lerp(next_city.position, road_km / _get_road_length())
	else:
		_body.position = current_city.position
