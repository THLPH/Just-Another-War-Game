class_name SupplySystem
extends Node
## Refills units that supplies can reach and runs down the ones they can't.
## What running out does to fighting and marching is up to the unit, see Unit.

## How much faster units fill up than they run down.
const REFILL_SPEED = 6.0
## Share of its full health a unit without supplies loses per day.
const STARVATION_PER_DAY = 0.1

@export var roster: UnitRoster
@export var supply_network: SupplyNetwork
@export var clock: GameClock

func _ready() -> void:
	clock.ticked.connect(_on_clock_ticked)

func _on_clock_ticked(hours: float) -> void:
	for unit in roster.units.duplicate(): # Starving units leave the roster as they die
		if supply_network.reaches(unit):
			unit.supply.refill(hours * REFILL_SPEED)
		elif not unit.supply.is_empty():
			unit.supply.use(hours)
		else:
			unit.health.take_damage(unit.type.max_health * STARVATION_PER_DAY * hours / 24.0)
