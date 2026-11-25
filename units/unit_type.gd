class_name UnitType
extends Resource
## Stats for a kind of unit. Put a new .tres made from this in units/types/ to add tanks,
## artillery, etc. Every nation can build it, unless its map says otherwise.

@export var display_name: String = ""
@export var max_health: float = 100.0
@export var damage_per_hour: float = 10.0
## How close an enemy has to be to fight.
@export var attack_range_km: float = 25.0
@export var speed_kmh: float = 30.0
@export var cost: Dictionary[Commodity, float] = {}
@export var build_hours: float = 8.0
## What it takes to keep one in the field.
@export var upkeep_per_day: Dictionary[Commodity, float] = {}
