class_name UnitType
extends Resource
## Stats for a kind of unit. Make a new .tres from this to add tanks, artillery, etc.

@export var display_name: String = ""
@export var max_health: float = 100.0
@export var damage_per_second: float = 10.0
## How close an enemy has to be to fight, in pixels.
@export var attack_range: float = 50.0
## Pixels per second.
@export var speed: float = 160.0
