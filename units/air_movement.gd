class_name AirMovement
extends UnitMovement
## Flies straight from city to city. Sent to an enemy city, it keeps flying sorties there:
## out, fight for a while, home, rearm, and again until there's nothing left to hit.

## Moving to another city can be this much further than a combat flight.
const FERRY_FACTOR = 2.0

var _target: City # What we're flying sorties against, or null
var _station_hours_left: float = 0.0
var _rest_hours_left: float = 0.0

func order_to(city: City) -> void:
	if _can_land(city):
		_target = null
		if city != current_city or is_moving():
			if not is_resting and _get_km_to(city) <= _unit.type.flight_radius_km * FERRY_FACTOR:
				_start_leg(city)
	elif can_strike(city):
		_target = city
		if is_moving():
			_start_leg(city)

func is_airborne() -> bool:
	return is_moving()

## Whether it's an enemy city we can reach and come home from.
func can_strike(city: City) -> bool:
	return city.owner_team != null and city.owner_team != _unit.team and _routes.can_enter(_unit.team, city) \
			and _world_map.get_distance_km(current_city.position, city.position) <= _unit.type.flight_radius_km

func has_orders() -> bool:
	return is_moving() or _target != null

func save_state() -> Dictionary:
	var state := super()
	state["target"] = _target.name if _target else &""
	state["station_hours_left"] = _station_hours_left
	state["rest_hours_left"] = _rest_hours_left
	return state

func load_state(state: Dictionary) -> void:
	super(state)
	_target = _world_map.get_city(state["target"])
	_station_hours_left = state["station_hours_left"]
	_rest_hours_left = state["rest_hours_left"]

func _advance(hours: float) -> void:
	if not is_moving():
		_wait_for_takeoff(hours)
	elif leg_km < get_leg_length():
		_fly(hours)
	else:
		_station_hours_left -= hours
		if _station_hours_left <= 0.0 or not is_engaged:
			_go_home()

func _wait_for_takeoff(hours: float) -> void:
	_rest_hours_left = maxf(_rest_hours_left - hours, 0.0)
	is_resting = _rest_hours_left > 0.0
	if _target != null and not is_resting and not _unit.supply.is_empty():
		if can_strike(_target):
			_start_leg(_target)
		else:
			_target = null

func _fly(hours: float) -> void:
	leg_km = minf(leg_km + _unit.get_speed_kmh() * hours, get_leg_length())
	if leg_km < get_leg_length():
		return
	if next_city == _target:
		_station_hours_left = _unit.type.hours_on_station
		is_engaged = true # Give combat a chance to find us something
	elif _can_land(next_city):
		_land()
	else:
		_go_home() # Lost the city while we were on our way

func _land() -> void:
	current_city = next_city
	next_city = null
	_rest_hours_left = _unit.type.rearm_hours
	is_resting = true
	arrived.emit(current_city)

func _go_home() -> void:
	if not is_engaged:
		_target = null # Nothing left to hit there
	var home := current_city if _can_land(current_city) else _find_nearest_own_city()
	if home == null:
		_unit.health.take_damage(INF) # Nowhere to land
	else:
		_start_leg(home)

func _find_nearest_own_city() -> City:
	var nearest: City = null
	for city in _world_map.get_team_cities(_unit.team):
		if nearest == null or _get_km_to(city) < _get_km_to(nearest):
			nearest = city
	return nearest

func _can_land(city: City) -> bool:
	return city.owner_team == _unit.team

func _get_km_to(city: City) -> float:
	return _world_map.get_distance_km(_unit.position, city.position)
