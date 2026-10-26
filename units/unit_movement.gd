class_name UnitMovement
extends Node
## Walks its body along the roads, one city at a time.

signal departed
signal arrived(city: City)
signal stopped

## The last city we were in.
var current_city: City
## The city we're walking to, or null when parked.
var next_city: City
## Set by combat while an enemy is in the way. We keep our orders and wait.
var is_blocked: bool = false

var _body: Node2D
var _world_map: WorldMap
var _speed: float
var _route: Array[City] = []

func setup(body: Node2D, world_map: WorldMap, start_city: City, speed: float) -> void:
	_body = body
	_world_map = world_map
	_speed = speed
	current_city = start_city
	_body.global_position = start_city.global_position
	_body.reset_physics_interpolation()

func is_moving() -> bool:
	return next_city != null

func get_heading() -> Vector2:
	if not is_moving():
		return Vector2.ZERO
	return _body.global_position.direction_to(next_city.global_position)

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
			departed.emit()
	elif not _route.is_empty() and _route[0] == current_city:
		# The new route comes straight back down this road, so turn around now
		current_city = next_city
		next_city = _route.pop_front()

func _physics_process(delta: float) -> void:
	if not is_moving() or is_blocked:
		return
	_body.global_position = _body.global_position.move_toward(next_city.global_position, _speed * delta)
	if _body.global_position.is_equal_approx(next_city.global_position):
		_reach_next_city()

func _reach_next_city() -> void:
	current_city = next_city
	next_city = null if _route.is_empty() else _route.pop_front()
	arrived.emit(current_city)
	if not is_moving():
		stopped.emit()
