class_name ProductionSystem
extends Node
## Turns finished builds into units. Losing a city loses whatever it was building.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var clock: GameClock

func _ready() -> void:
	clock.ticked.connect(_on_clock_ticked)
	roster.unit_arrived.connect(func(_unit: Unit, city: City): _drop_lost_builds(city))

func _on_clock_ticked(_hours: float) -> void:
	for city in world_map.cities:
		var finished := city.production.pop_finished(clock.hours)
		if finished != null:
			roster.spawn(finished, city.owner_team, city)

func _drop_lost_builds(city: City) -> void:
	if city.is_occupied() and not city.production.queue.is_empty():
		city.production.clear()
