class_name Budget
extends Node
## Works out what a team earns after upkeep. For the AI and the UI.

@export var world_map: WorldMap
@export var roster: UnitRoster

func get_income_per_day(team: Team, commodity: Commodity) -> float:
	var income := 0.0
	for city in world_map.cities:
		if city.owner_team == team:
			income += city.get_income_per_day(commodity)
	for unit in roster.units:
		if unit.team == team:
			income -= unit.type.upkeep_per_day.get(commodity, 0.0)
	return income

## Whether the team can keep one more unit of this type running.
func can_sustain(team: Team, type: UnitType) -> bool:
	return type.upkeep_per_day.keys().all(func(commodity: Commodity):
		return get_income_per_day(team, commodity) >= type.upkeep_per_day[commodity])
