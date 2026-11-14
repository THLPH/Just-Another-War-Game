class_name UnitType
extends Resource
## Stats for a kind of unit. Make a new .tres from this to add tanks, artillery, etc.,
## then list it in the `unit_types` of every team that can build it.

@export var display_name: String = ""
@export var max_health: float = 100.0
@export var damage_per_hour: float = 10.0
## How close an enemy has to be to fight.
@export var attack_range_km: float = 25.0
@export var speed_kmh: float = 30.0
@export var cost: Dictionary[Commodity, float] = {}
@export var build_hours: float = 8.0
