class_name Unit
extends Node2D
## A unit on the map. Ties its parts together, the parts do the actual work.
## Create units with UnitRoster.spawn(), and give them orders through Commands.

signal arrived(unit: Unit, city: City) ## Host only
signal died(unit: Unit) ## Host only

@export var health: Health
@export var counter: UnitCounter

var type: UnitType
var team: Team
var movement: UnitMovement

## Has to run before the unit enters the tree, that's when the host's values come in.
func setup(unit_type: UnitType, unit_team: Team, start_city: City, world_map: WorldMap,
		routes: RoutePlanner, clock: GameClock) -> void:
	type = unit_type
	team = unit_team
	movement = AirMovement.new() if type.flies else RoadMovement.new()
	movement.name = "Movement"
	add_child(movement)
	move_child(movement, 0) # Before the synchronizer, which sets its values
	movement.arrived.connect(func(city: City): arrived.emit(self, city))
	health.died.connect(func(): died.emit(self))

	health.setup(type.max_health)
	movement.setup(self, world_map, routes, clock, start_city)

## What this team calls it, like "Leclerc".
func get_display_name() -> String:
	return team.unit_names[type]

func order_move_to(city: City) -> void:
	movement.order_to(city)

func is_moving() -> bool:
	return movement.is_moving()

func get_current_city() -> City:
	return movement.current_city

## What it counts as when it's shot at right now.
func get_target_class() -> String:
	return type.grounded_class if type.flies and not movement.is_airborne() else type.target_class

func can_fight() -> bool:
	return not movement.is_resting

## Parked in a city our team owns.
func is_garrisoned() -> bool:
	return not is_moving() and get_current_city().owner_team == team

func save_state() -> Dictionary:
	return {
		"type": type.id,
		"team": team.id,
		"health": health.current,
		"movement": movement.save_state(),
	}

func load_state(state: Dictionary) -> void:
	health.current = state["health"]
	movement.load_state(state["movement"])
