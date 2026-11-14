class_name EconomySystem
extends Node
## Pays every team for the cities it holds.

@export var world_map: WorldMap
@export var treasuries: Treasuries
@export var clock: GameClock

func _ready() -> void:
	clock.ticked.connect(_on_clock_ticked)

func _on_clock_ticked(hours: float) -> void:
	for city in world_map.cities:
		if city.owner_team != null:
			for commodity in city.output_per_day:
				treasuries.add(city.owner_team, commodity, city.get_income_per_day(commodity) * hours / 24.0)
