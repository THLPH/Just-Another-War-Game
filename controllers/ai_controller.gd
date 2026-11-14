class_name AIController
extends Node
## Plays every team that has no player: builds units when it can afford them and sends
## spare ones to the nearest city it doesn't own.
## Gives the same commands players do, so it never needs special rules.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var seats: Seats
@export var commands: Commands
@export var clock: GameClock
## Game hours between decisions.
@export var think_interval: float = 1.0

var _hours_until_thinking: float = think_interval

func _ready() -> void:
	clock.ticked.connect(_on_clock_ticked)

func _on_clock_ticked(hours: float) -> void:
	_hours_until_thinking -= hours
	if _hours_until_thinking <= 0.0:
		_hours_until_thinking = think_interval
		for team in seats.get_ai_teams():
			_build_units(team)
			_move_units(team)

func _build_units(team: Team) -> void:
	for city in world_map.cities:
		if city.can_build_units(team) and city.production.queue.is_empty():
			commands.build(team, city, team.unit_types.pick_random())

func _move_units(team: Team) -> void:
	for unit in roster.get_team_units(team):
		if unit.is_moving() or _is_last_defender(unit):
			continue
		var target := _get_nearest_target(team, unit.get_current_city())
		if target != null:
			commands.move(team, unit, target)

# Homeland cities are where units come from, so never leave one empty
func _is_last_defender(unit: Unit) -> bool:
	var city := unit.get_current_city()
	return city.homeland_team == unit.team and not roster.units.any(func(other: Unit):
		return other != unit and other.team == unit.team \
				and not other.is_moving() and other.get_current_city() == city)

func _get_nearest_target(team: Team, from: City) -> City:
	var nearest: City = null
	var nearest_km := INF
	for city in world_map.cities:
		if city.owner_team == team:
			continue
		var route := world_map.find_route(from, city)
		var length_km := world_map.get_route_km(route)
		if not route.is_empty() and length_km < nearest_km:
			nearest = city
			nearest_km = length_km
	return nearest
