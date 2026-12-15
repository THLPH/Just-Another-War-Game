class_name UnitMovement
extends Node
## Base for how units get around, one straight leg at a time. RoadMovement marches,
## AirMovement flies. Everyone plays the legs on their own screen, but only the host decides
## what comes next and its updates always win.

signal arrived(city: City) ## Host only

## The last city we were in. For aircraft, the one they fly from.
var current_city: City
## Where this leg ends, or null when parked.
var next_city: City
var leg_start: Vector2
## How far we are on this leg. The position follows from this, not the other way around:
## at 1x a unit moves too little per tick for map coordinates to keep up with.
var leg_km: float = 0.0
## Set by combat while an enemy is in the way. We keep our orders and wait.
var is_blocked: bool = false
## Set by combat while we're shooting at something. Host only.
var is_engaged: bool = false
## Can't fight or leave for now. Only aircraft do this, to rearm.
var is_resting: bool = false

# These, leg_start, is_blocked and is_resting go over the network. The distance comes last,
# it completes the picture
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
var synced_leg_km: float:
	get:
		return leg_km
	set(value):
		leg_km = value
		_update_position()

var _unit: Unit
var _world_map: WorldMap
var _routes: RoutePlanner

func setup(unit: Unit, world_map: WorldMap, routes: RoutePlanner, clock: GameClock, start_city: City) -> void:
	_unit = unit
	_world_map = world_map
	_routes = routes
	current_city = start_city
	_update_position()
	clock.advanced.connect(_on_clock_advanced)

## Go to a city. What that means depends on how the unit moves and whose city it is.
func order_to(_city: City) -> void:
	pass

func is_moving() -> bool:
	return next_city != null

func is_airborne() -> bool:
	return false

func get_heading() -> Vector2:
	return leg_start.direction_to(next_city.position) if is_moving() else Vector2.ZERO

func get_hours_to_next_city() -> float:
	return (get_leg_length() - leg_km) / _unit.get_speed_kmh() if is_moving() else 0.0

func get_leg_length() -> float:
	return _world_map.get_distance_km(leg_start, next_city.position)

func save_state() -> Dictionary:
	return {
		"current_city": current_city_name,
		"next_city": next_city_name,
		"leg_start": leg_start,
		"leg_km": leg_km,
		"is_resting": is_resting,
	}

func load_state(state: Dictionary) -> void:
	current_city_name = state["current_city"]
	next_city_name = state["next_city"]
	leg_start = state["leg_start"]
	leg_km = state["leg_km"]
	is_resting = state["is_resting"]
	_update_position()

## Host only. Moves on by this many game hours.
func _advance(_hours: float) -> void:
	pass

func _start_leg(to: City) -> void:
	leg_start = _unit.position
	leg_km = 0.0
	next_city = to

func _on_clock_advanced(hours: float) -> void:
	if is_multiplayer_authority():
		_advance(hours)
	elif is_moving() and not is_blocked:
		# Wait at the end for the host to say what's next
		leg_km = minf(leg_km + _unit.get_speed_kmh() * hours, get_leg_length())
	_update_position()

func _update_position() -> void:
	if is_moving():
		_unit.position = leg_start.lerp(next_city.position, leg_km / maxf(get_leg_length(), 0.001))
	else:
		_unit.position = current_city.position
