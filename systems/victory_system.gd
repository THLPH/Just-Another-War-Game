class_name VictorySystem
extends Node
## A team wins by holding enough of the map, or by being the last one left.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var clock: GameClock
@export var result: MatchResult

func _ready() -> void:
	clock.ticked.connect(_on_clock_ticked)

func get_cities_to_win() -> int:
	return ceili(world_map.cities.size() * world_map.data.cities_to_win)

func _on_clock_ticked(_hours: float) -> void:
	if result.winner != null:
		return
	var city_counts: Dictionary[Team, int] = {}
	for city in world_map.cities:
		if city.owner_team != null:
			city_counts[city.owner_team] = city_counts.get(city.owner_team, 0) + 1
	for team in city_counts:
		if city_counts[team] >= get_cities_to_win() or _is_last_one_left(team, city_counts):
			result.winner = team
			clock.speed = GameClock.PAUSED
			return

func _is_last_one_left(team: Team, city_counts: Dictionary[Team, int]) -> bool:
	return city_counts.size() == 1 and roster.units.all(func(unit: Unit): return unit.team == team)
