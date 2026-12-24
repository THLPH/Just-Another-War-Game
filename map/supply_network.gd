class_name SupplyNetwork
extends Node
## Which cities are in supply. Supply starts in a nation's homeland cities and follows the
## roads through every city it holds, so taking one city can cut off everything behind it.
## Allies share supply, both the roads and where it comes from.

@export var world_map: WorldMap
@export var diplomacy: Diplomacy

var _is_outdated: bool = true
var _supplied: Dictionary[Team, Dictionary] = {} # Team -> cities it can get supplies in

func _ready() -> void:
	for city in world_map.cities:
		city.owner_changed.connect(func(_city: City): _mark_outdated())
	diplomacy.changed.connect(_mark_outdated)
	_refresh()

## Whether a city's owner can get supplies there.
func is_supplied(city: City) -> bool:
	if _is_outdated:
		_refresh()
	return not city.is_cut_off

## Whether a unit is somewhere supplies can get to: in a supplied city of its own or an
## ally's, or on a road to or from one.
func reaches(unit: Unit) -> bool:
	return _is_source_for(unit, unit.get_current_city()) \
			or (unit.is_moving() and _is_source_for(unit, unit.movement.next_city))

## The cities a team would have cut off if it lost this one.
func find_cut_off_by_losing(lost_city: City) -> Array[City]:
	var team := lost_city.owner_team
	var still_supplied := _find_supplied(team, lost_city)
	return world_map.get_team_cities(team).filter(func(city: City):
		return city != lost_city and is_supplied(city) and city not in still_supplied)

func _is_source_for(unit: Unit, city: City) -> bool:
	if _is_outdated:
		_refresh()
	return city in _supplied[unit.team]

func _mark_outdated() -> void:
	if not _is_outdated:
		_is_outdated = true
		_refresh_if_outdated.call_deferred() # A save changes many cities at once

func _refresh_if_outdated() -> void:
	if _is_outdated:
		_refresh()

func _refresh() -> void:
	_is_outdated = false
	for team in world_map.teams:
		_supplied[team] = _find_supplied(team)
		for city in world_map.get_team_cities(team):
			city.is_cut_off = city not in _supplied[team]
	for city in world_map.get_team_cities(null):
		city.is_cut_off = false

# Spreads out from the homeland cities the team and its allies still hold
func _find_supplied(team: Team, without: City = null) -> Dictionary[City, bool]:
	var supplied: Dictionary[City, bool] = {}
	var friends := diplomacy.get_allies(team)
	friends.append(team)
	var open: Array[City] = []
	for city in world_map.cities:
		if city != without and city.owner_team in friends and city.homeland_team == city.owner_team:
			supplied[city] = true
			open.append(city)
	while not open.is_empty():
		for neighbor in open.pop_back().neighbors:
			if neighbor != without and neighbor.owner_team in friends and neighbor not in supplied:
				supplied[neighbor] = true
				open.append(neighbor)
	return supplied
