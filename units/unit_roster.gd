class_name UnitRoster
extends Node2D
## Every living unit in the game, on every player's screen.
## Listen here instead of to single units.

signal unit_added(unit: Unit)
signal unit_removed(unit: Unit)
signal unit_arrived(unit: Unit, city: City) ## Host only

@export var world_map: WorldMap
@export var routes: RoutePlanner
@export var clock: GameClock
@export var unit_scene: PackedScene
@export var spawner: MultiplayerSpawner

var units: Array[Unit] = []

var _units_by_name: Dictionary[StringName, Unit] = {}

func _ready() -> void:
	spawner.spawn_function = _create_unit
	spawner.spawned.connect(_register) # Units the host sent us

## Host only, everyone else gets the unit automatically.
func spawn(type: UnitType, team: Team, city: City) -> Unit:
	var unit: Unit = spawner.spawn([Catalog.get_id(type), team.id, city.name])
	_register(unit)
	return unit

func get_team_units(team: Team) -> Array[Unit]:
	return units.filter(func(unit: Unit): return unit.team == team)

## Unit by node name (the same on every machine), or null.
func get_unit(unit_name: String) -> Unit:
	return _units_by_name.get(StringName(unit_name))

# Runs on every machine for each new unit
func _create_unit(data: Array) -> Unit:
	var unit: Unit = unit_scene.instantiate()
	unit.setup(Catalog.get_unit_type(data[0]), world_map.get_team(data[1]), world_map.get_city(data[2]),
			world_map, routes, clock)
	return unit

func _register(unit: Unit) -> void:
	unit.arrived.connect(unit_arrived.emit)
	unit.died.connect(_on_unit_died)
	unit.tree_exiting.connect(_unregister.bind(unit)) # How other players see a unit die
	units.append(unit)
	_units_by_name[unit.name] = unit
	unit_added.emit(unit)

func _on_unit_died(unit: Unit) -> void:
	_unregister(unit) # Right away, so it can't get another hit in
	unit.queue_free()

func _unregister(unit: Unit) -> void:
	if unit in units:
		units.erase(unit)
		_units_by_name.erase(unit.name)
		unit_removed.emit(unit)
