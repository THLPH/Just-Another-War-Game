class_name UnitRoster
extends Node2D
## Every living unit in the game. Units placed under this node in the editor join
## automatically, use spawn() for new ones. Listen here instead of to single units.

signal unit_added(unit: Unit)
signal unit_removed(unit: Unit)
signal unit_arrived(unit: Unit, city: City)
signal parking_changed

@export var world_map: WorldMap
@export var unit_scene: PackedScene

var units: Array[Unit] = []

func _ready() -> void:
	for child in get_children():
		if child is Unit:
			_register(child)

func spawn(type: UnitType, team: Team, city: City) -> Unit:
	var unit: Unit = unit_scene.instantiate()
	unit.type = type
	unit.team = team
	unit.start_city = city
	add_child(unit)
	_register(unit)
	return unit

func get_team_units(team: Team) -> Array[Unit]:
	return units.filter(func(unit: Unit): return unit.team == team)

func _register(unit: Unit) -> void:
	unit.arrived.connect(unit_arrived.emit)
	unit.parking_changed.connect(parking_changed.emit)
	unit.died.connect(_remove)
	unit.setup(world_map)
	units.append(unit)
	unit_added.emit(unit)

func _remove(unit: Unit) -> void:
	units.erase(unit)
	unit_removed.emit(unit)
	unit.queue_free()
