class_name Unit
extends Node2D
## A unit on the map. Ties its parts together, the parts do the actual work.
## Create units with UnitRoster.spawn(), and give them orders through Commands.

signal arrived(unit: Unit, city: City) ## Host only
signal died(unit: Unit) ## Host only

@export var health: Health
@export var movement: UnitMovement
@export var counter: UnitCounter

var type: UnitType
var team: Team

## Has to run before the unit enters the tree, that's when the host's values come in.
func setup(unit_type: UnitType, unit_team: Team, start_city: City, world_map: WorldMap, routes: RoutePlanner, clock: GameClock) -> void:
	type = unit_type
	team = unit_team
	movement.arrived.connect(func(city: City): arrived.emit(self, city))
	health.died.connect(func(): died.emit(self))

	health.setup(type.max_health)
	movement.setup(self, world_map, routes, clock, start_city)

func order_move_to(city: City) -> void:
	movement.order_to(city)

func is_moving() -> bool:
	return movement.is_moving()

func get_current_city() -> City:
	return movement.current_city

## Parked in a city our team owns.
func is_garrisoned() -> bool:
	return not is_moving() and get_current_city().owner_team == team

func save_state() -> Dictionary:
	return {
		"type": Catalog.get_id(type),
		"team": team.id,
		"health": health.current,
		"movement": movement.save_state(),
	}

func load_state(state: Dictionary) -> void:
	health.current = state["health"]
	movement.load_state(state["movement"])
