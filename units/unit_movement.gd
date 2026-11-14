class_name UnitMovement
extends Node
## Walks its body along the roads, one city at a time.
## The host does the walking, everyone else follows along.

signal arrived(city: City) ## Host only
signal parking_changed ## Left a city or stopped in one

# Other players' copies run a bit faster so they can catch up after lag
const CATCH_UP_SPEED = 1.25
const MAX_LAG_DISTANCE = 60.0

## The last city we were in.
var current_city: City
## The city we're walking to, or null when parked.
var next_city: City:
	set(value):
		var was_moving := is_moving()
		next_city = value
		if is_moving() != was_moving:
			parking_changed.emit()
## How far we are between the two. The position follows from this, not the other way
## around: at 1x a unit moves too little per tick for screen coordinates to keep up with.
var road_km: float = 0.0
## Set by combat while an enemy is in the way. We keep our orders and wait.
var is_blocked: bool = false

# These three are what goes over the network. The road comes last, it completes the picture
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
		if not is_node_ready() or _body.position.distance_to(_get_road_position()) > MAX_LAG_DISTANCE:
			_snap_to_road()

var _body: Node2D
var _world_map: WorldMap
var _clock: GameClock
var _speed_kmh: float
var _route: Array[City] = []

func setup(body: Node2D, world_map: WorldMap, clock: GameClock, start_city: City, speed_kmh: float) -> void:
	_body = body
	_world_map = world_map
	_clock = clock
	_speed_kmh = speed_kmh
	current_city = start_city
	_snap_to_road()
	_clock.ticked.connect(_walk)

func is_moving() -> bool:
	return next_city != null

func get_heading() -> Vector2:
	if not is_moving():
		return Vector2.ZERO
	return current_city.position.direction_to(next_city.position)

func get_hours_to_next_city() -> float:
	return (_get_road_length() - road_km) / _speed_kmh if is_moving() else 0.0

func order_to(destination: City) -> void:
	# Mid-road, plan from the city we're heading to so we never leave the road
	var route := _world_map.find_route(next_city if is_moving() else current_city, destination)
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
	_snap_to_road()

func _walk(hours: float) -> void:
	if not is_moving() or is_blocked:
		return
	road_km += _speed_kmh * hours
	while is_moving() and road_km >= _get_road_length():
		road_km -= _get_road_length()
		current_city = next_city
		next_city = null if _route.is_empty() else _route.pop_front()
		arrived.emit(current_city)
	if not is_moving():
		road_km = 0.0
	_body.position = _get_road_position()

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		var pixels_per_second := _speed_kmh / _world_map.km_per_pixel * _clock.speed / 3600.0
		_body.position = _body.position.move_toward(
				_get_road_position(), pixels_per_second * CATCH_UP_SPEED * delta)

func _get_road_length() -> float:
	return _world_map.get_distance_km(current_city.position, next_city.position)

func _get_road_position() -> Vector2:
	if not is_moving():
		return current_city.position
	return current_city.position.lerp(next_city.position, road_km / _get_road_length())

func _snap_to_road() -> void:
	_body.position = _get_road_position()
	_body.reset_physics_interpolation()
