class_name Unit
extends Node2D
## A unit on the map. Ties its parts together, the parts do the actual work.
## Everything outside this scene should talk to the unit, not to its parts.

signal arrived(unit: Unit, city: City)
signal parking_changed ## Left a city or stopped in one
signal died(unit: Unit)

@export var type: UnitType
@export var team: Team
@export var start_city: City

@onready var health: Health = $Health
@onready var movement: UnitMovement = $Movement
@onready var counter: UnitCounter = $Counter

## Called by the roster once the unit is in the game.
func setup(world_map: WorldMap) -> void:
	movement.departed.connect(parking_changed.emit)
	movement.stopped.connect(parking_changed.emit)
	movement.arrived.connect(func(city: City): arrived.emit(self, city))
	health.changed.connect(func(): counter.health_fraction = health.get_fraction())
	health.died.connect(func(): died.emit(self))

	counter.color = team.unit_color
	health.setup(type.max_health)
	movement.setup(self, world_map, start_city, type.speed)

func order_move_to(city: City) -> void:
	movement.order_to(city)

func is_moving() -> bool:
	return movement.is_moving()

func get_current_city() -> City:
	return movement.current_city

func is_enemy_of(other: Unit) -> bool:
	return team != other.team

## Parked in a city our team owns.
func is_garrisoned() -> bool:
	return not is_moving() and get_current_city().owner_team == team
