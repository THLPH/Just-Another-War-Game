class_name CaptureSystem
extends Node
## Hands a city over to whoever marches in, unless they're at peace with its owner or
## someone is still defending it.

@export var roster: UnitRoster
@export var diplomacy: Diplomacy
@export var clock: GameClock

func _ready() -> void:
	roster.unit_arrived.connect(_try_capture) # Marching through counts too
	clock.ticked.connect(_on_clock_ticked)

func _on_clock_ticked(_hours: float) -> void:
	for unit in roster.units:
		if not unit.is_moving():
			_try_capture(unit, unit.get_current_city())

func _try_capture(unit: Unit, city: City) -> void:
	if city.owner_team == unit.team or unit.type.flies:
		return
	if city.owner_team != null and not diplomacy.is_at_war(unit.team, city.owner_team):
		return
	if not _is_defended_against(unit, city):
		city.owner_team = unit.team
		city.production.clear() # Whatever was being built is lost

func _is_defended_against(unit: Unit, city: City) -> bool:
	return roster.units.any(func(other: Unit):
		return not other.is_moving() and other.get_current_city() == city \
				and diplomacy.is_at_war(unit.team, other.team))
