class_name Situation
extends RefCounted
## What the war looks like right now to one team. This is the model half of the AI:
## a snapshot it can plan on without touching the real thing.

const NO_UNITS: Array[Unit] = []

var team: Team
var own_cities: Array[City] = []
var own_units: Array[Unit] = []

var _diplomacy: Diplomacy
var _parked: Dictionary[City, Dictionary] = {} # City -> team -> units
var _incoming: Dictionary[City, Dictionary] = {} # Same, by the next city on their way
var _units_by_team: Dictionary[Team, Array] = {}

func _init(for_team: Team, world_map: WorldMap, roster: UnitRoster, diplomacy: Diplomacy) -> void:
	team = for_team
	_diplomacy = diplomacy
	own_cities = world_map.get_team_cities(team)
	for unit in roster.units:
		var place := _incoming if unit.is_moving() else _parked
		var city := unit.movement.next_city if unit.is_moving() else unit.get_current_city()
		_add(place.get_or_add(city, {}), unit)
		_add(_units_by_team, unit)
	own_units = get_units_of(team)

func get_units_of(other: Team) -> Array[Unit]:
	return _units_by_team.get(other, NO_UNITS)

func get_garrison(city: City) -> Array[Unit]:
	return _parked.get(city, {}).get(team, NO_UNITS)

func get_reinforcements(city: City) -> Array[Unit]:
	return _incoming.get(city, {}).get(team, NO_UNITS)

## Everyone who'd fight us there: units in the city and enemies about to arrive.
## With `as_enemy`, also counts that team as if we were at war already.
func get_defenders(city: City, as_enemy: Team = null) -> Array[Unit]:
	return _collect_hostile(_parked.get(city, {}), as_enemy) + _collect_hostile(_incoming.get(city, {}), as_enemy)

## Enemies on their way to one of our cities or one road away from it.
func get_threat(city: City) -> Array[Unit]:
	var threat := _collect_hostile(_incoming.get(city, {}), null)
	for neighbor in city.neighbors:
		threat.append_array(_collect_hostile(_parked.get(neighbor, {}), null))
	return threat

func is_target(city: City) -> bool:
	return city.owner_team == null or _diplomacy.is_at_war(team, city.owner_team)

## Our cities with something to attack next door.
func get_front() -> Array[City]:
	return own_cities.filter(func(city: City): return city.neighbors.any(is_target))

func _collect_hostile(by_team: Dictionary, as_enemy: Team) -> Array[Unit]:
	var units: Array[Unit] = []
	for other: Team in by_team:
		if other != team and (other == as_enemy or _diplomacy.is_at_war(team, other)):
			units.append_array(by_team[other])
	return units

func _add(by_team: Dictionary, unit: Unit) -> void:
	if unit.team not in by_team:
		var units: Array[Unit] = []
		by_team[unit.team] = units
	by_team[unit.team].append(unit)
