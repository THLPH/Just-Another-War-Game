class_name CaptureSystem
extends Node
## Hands a city over when a unit reaches it. All capture rules live here.

@export var roster: UnitRoster

func _ready() -> void:
	roster.unit_arrived.connect(_on_unit_arrived)

func _on_unit_arrived(unit: Unit, city: City) -> void:
	city.owner_team = unit.team
