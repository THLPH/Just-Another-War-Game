class_name UnitType
extends RefCounted
## Stats for a kind of unit. Comes from a unit set, see unit_sets/README.md.

var id: String
var display_name: String
## A letter or two for its counter on the map.
var symbol: String
var max_health: float
## What it counts as when someone shoots at it, like "soft" or "armored".
var target_class: String
var damage_per_hour: Dictionary[String, float] = {} ## By the target's class
var attack_range_km: float
var speed_kmh: float
var cost: Dictionary[Commodity, float] = {}
var build_hours: float
## What it takes to keep one in the field.
var upkeep_per_day: Dictionary[Commodity, float] = {}
## How long it lasts when it's cut off.
var supply_hours: float

## Aircraft fly sorties from a city instead of marching. The rest is only for them.
var flies: bool = false
var grounded_class: String ## What it counts as while parked
var flight_radius_km: float
var hours_on_station: float
var rearm_hours: float

## Rough worth, for comparing losses.
func get_price() -> float:
	var price := 0.0
	for commodity in cost:
		price += cost[commodity]
	return price
