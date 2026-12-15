class_name RoadMovement
extends UnitMovement
## Marches along the roads, city by city.

var _route: Array[City] = []

func order_to(city: City) -> void:
	# Mid-road, plan from the city we're heading to so we never leave the road
	var route := _routes.find_route(_unit.team, next_city if is_moving() else current_city, city)
	if route.is_empty():
		return
	route.pop_front() # Where we're planning from
	_route = route

	if not is_moving():
		if not _route.is_empty():
			_start_leg(_route.pop_front())
	elif not _route.is_empty() and _route[0] == current_city:
		# The new route comes straight back down this road, so turn around now
		current_city = next_city
		_start_leg(_route.pop_front())

func save_state() -> Dictionary:
	var state := super()
	state["route"] = PackedStringArray(_route.map(func(city: City): return city.name))
	return state

func load_state(state: Dictionary) -> void:
	super(state)
	_route.assign(Array(state["route"]).map(_world_map.get_city))

func _advance(hours: float) -> void:
	if not is_moving() or is_blocked:
		return
	leg_km += _unit.get_speed_kmh() * hours
	while is_moving() and leg_km >= get_leg_length():
		_reach_next_city()

func _reach_next_city() -> void:
	var extra_km := leg_km - get_leg_length()
	current_city = next_city
	next_city = null
	_update_position()
	if not _route.is_empty():
		_start_leg(_route.pop_front())
		leg_km = extra_km
	arrived.emit(current_city)
