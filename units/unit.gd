class_name Unit
extends Node2D
## A unit on the map. Ties its parts together, the parts do the actual work.
## Create units with UnitRoster.spawn(), and give them orders through Commands.

signal arrived(unit: Unit, city: City) ## Host only
signal died(unit: Unit) ## Host only
signal parking_changed ## Left a city or stopped in one

@export var health: Health
@export var movement: UnitMovement
@export var counter: UnitCounter

var type: UnitType
var team: Team

## Has to run before the unit enters the tree, that's when the host's values come in.
func setup(unit_type: UnitType, unit_team: Team, start_city: City, world_map: WorldMap, clock: GameClock) -> void:
	type = unit_type
	team = unit_team
	movement.parking_changed.connect(parking_changed.emit)
	movement.arrived.connect(func(city: City): arrived.emit(self, city))
	health.changed.connect(func(): counter.health_fraction = health.get_fraction())
	health.died.connect(func(): died.emit(self))

	counter.color = team.unit_color
	health.setup(type.max_health)
	movement.setup(self, world_map, clock, start_city, type.speed_kmh)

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

func save_state() -> Dictionary:
	return {
		"type": type.resource_path,
		"team": team.resource_path,
		"health": health.current,
		"movement": movement.save_state(),
	}

func load_state(state: Dictionary) -> void:
	health.current = state["health"]
	movement.load_state(state["movement"])
