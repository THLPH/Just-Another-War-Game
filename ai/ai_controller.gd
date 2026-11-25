class_name AIController
extends Node
## Gives every nation without a player a turn to think, spread out so they don't all
## think at once.

@export var world_map: WorldMap
@export var seats: Seats
@export var planner: AIPlanner
@export var clock: GameClock
## Game hours between decisions.
@export var think_interval: float = 1.0

var _next_thought_at: Dictionary[Team, float] = {}

func _ready() -> void:
	for i in world_map.teams.size():
		_next_thought_at[world_map.teams[i]] = think_interval * i / world_map.teams.size()
	clock.ticked.connect(_on_clock_ticked)

func _on_clock_ticked(_hours: float) -> void:
	for team in seats.get_ai_teams():
		if clock.hours >= _next_thought_at[team]:
			_next_thought_at[team] = clock.hours + think_interval
			planner.plan(team)
