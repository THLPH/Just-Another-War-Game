class_name UnitMovement
extends Node
## Walks its body along the roads, one city at a time.
## The host does the walking, everyone else follows the positions it sends.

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
## Set by combat while an enemy is in the way. We keep our orders and wait.
var is_blocked: bool = false

# These three are what goes over the network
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
var synced_position: Vector2:
	get:
		return _body.position
	set(value):
		_host_position = value
		if not is_node_ready() or _body.position.distance_to(value) > MAX_LAG_DISTANCE:
			_body.position = value
			_body.reset_physics_interpolation()

var _body: Node2D
var _world_map: WorldMap
var _speed: float
var _route: Array[City] = []
var _host_position: Vector2

func setup(body: Node2D, world_map: WorldMap, start_city: City, speed: float) -> void:
	_body = body
	_world_map = world_map
	_speed = speed
	current_city = start_city
	_body.position = start_city.position
	_host_position = start_city.position

func is_moving() -> bool:
	return next_city != null

func get_heading() -> Vector2:
	if not is_moving():
		return Vector2.ZERO
	return _body.position.direction_to(next_city.position)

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
		current_city = next_city
		next_city = _route.pop_front()

func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_walk(delta)
	else:
		_body.position = _body.position.move_toward(_host_position, _speed * CATCH_UP_SPEED * delta)

func _walk(delta: float) -> void:
	if not is_moving() or is_blocked:
		return
	_body.position = _body.position.move_toward(next_city.position, _speed * delta)
	if _body.position.is_equal_approx(next_city.position):
		_reach_next_city()

func _reach_next_city() -> void:
	current_city = next_city
	next_city = null if _route.is_empty() else _route.pop_front()
	arrived.emit(current_city)
