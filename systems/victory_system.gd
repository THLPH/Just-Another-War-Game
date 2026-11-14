class_name VictorySystem
extends Node
## A team is out once it has no cities and no units. The last one standing wins.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var clock: GameClock
@export var result: MatchResult

func _ready() -> void:
	clock.ticked.connect(_on_clock_ticked)

func _on_clock_ticked(_hours: float) -> void:
	if result.winner != null:
		return
	var alive := world_map.teams.filter(_is_alive)
	if alive.size() == 1:
		result.winner = alive[0]
		clock.speed = GameClock.PAUSED

func _is_alive(team: Team) -> bool:
	return world_map.cities.any(func(city: City): return city.owner_team == team) \
			or not roster.get_team_units(team).is_empty()
