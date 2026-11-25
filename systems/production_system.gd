class_name ProductionSystem
extends Node
## Turns finished builds into units.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var clock: GameClock

func _ready() -> void:
	clock.ticked.connect(_on_clock_ticked)

func _on_clock_ticked(_hours: float) -> void:
	for city in world_map.cities:
		var finished := city.production.pop_finished(clock.hours)
		if finished != null:
			roster.spawn(finished, city.owner_team, city)
