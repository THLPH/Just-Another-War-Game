class_name UnitRoster
extends Node2D
## Every living unit in the game, on every player's screen.
## Listen here instead of to single units.

signal unit_added(unit: Unit)
signal unit_removed(unit: Unit)
signal unit_arrived(unit: Unit, city: City) ## Host only
signal parking_changed

@export var world_map: WorldMap
@export var clock: GameClock
@export var unit_scene: PackedScene
@export var spawner: MultiplayerSpawner

var units: Array[Unit] = []

func _ready() -> void:
	spawner.spawn_function = _create_unit
	spawner.spawned.connect(_register) # Units the host sent us

## Host only, everyone else gets the unit automatically.
func spawn(type: UnitType, team: Team, city: City) -> Unit:
	var unit: Unit = spawner.spawn([type.resource_path, team.resource_path, city.name])
	_register(unit)
	return unit

func get_team_units(team: Team) -> Array[Unit]:
	return units.filter(func(unit: Unit): return unit.team == team)

## Unit by node name (the same on every machine), or null.
func get_unit(unit_name: String) -> Unit:
	for unit in units:
		if unit.name == unit_name:
			return unit
	return null

# Runs on every machine for each new unit
func _create_unit(data: Array) -> Unit:
	var unit: Unit = unit_scene.instantiate()
	unit.setup(load(data[0]), load(data[1]), world_map.get_city(data[2]), world_map, clock)
	return unit

func _register(unit: Unit) -> void:
	unit.arrived.connect(unit_arrived.emit)
	unit.parking_changed.connect(parking_changed.emit)
	unit.died.connect(_on_unit_died)
	unit.tree_exiting.connect(_unregister.bind(unit)) # How other players see a unit die
	units.append(unit)
	unit_added.emit(unit)

func _on_unit_died(unit: Unit) -> void:
	_unregister(unit) # Right away, so it can't get another hit in
	unit.queue_free()

func _unregister(unit: Unit) -> void:
	if unit in units:
		units.erase(unit)
		unit_removed.emit(unit)
