class_name EconomySystem
extends Node
## Pays every team for the cities it holds, and charges upkeep for its units.

## Game hours between payments.
const PAY_INTERVAL = 0.1

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var treasuries: Treasuries
@export var clock: GameClock

var _unpaid_hours: float = 0.0

func _ready() -> void:
	clock.ticked.connect(_on_clock_ticked)

func _on_clock_ticked(hours: float) -> void:
	_unpaid_hours += hours
	if _unpaid_hours >= PAY_INTERVAL:
		_pay(_unpaid_hours / 24.0)
		_unpaid_hours = 0.0

func _pay(days: float) -> void:
	for city in world_map.cities:
		if city.owner_team != null:
			for commodity in city.output_per_day:
				treasuries.add(city.owner_team, commodity, city.get_income_per_day(commodity) * days)
	for unit in roster.units:
		for commodity in unit.type.upkeep_per_day:
			treasuries.remove(unit.team, commodity, unit.type.upkeep_per_day[commodity] * days)
