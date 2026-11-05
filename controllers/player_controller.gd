class_name PlayerController
extends Node2D
## Turns mouse input into selections and orders.
## Left click selects (Shift adds/removes), right click sends the selection to a city.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var seats: Seats
@export var commands: Commands

var selected_units: Array[Unit] = []

func _ready() -> void:
	roster.unit_removed.connect(_deselect)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			_select_at(get_global_mouse_position(), event.shift_pressed)
		MOUSE_BUTTON_RIGHT:
			_order_selected_to(get_global_mouse_position())

func _select_at(point: Vector2, add_to_selection: bool) -> void:
	var unit := _get_own_unit_at(point)
	if not add_to_selection:
		_clear_selection()
	if unit == null:
		return
	if unit in selected_units:
		_deselect(unit)
	else:
		_select(unit)

func _order_selected_to(point: Vector2) -> void:
	var city := world_map.get_city_at(point)
	if city != null and not selected_units.is_empty():
		commands.request_move(selected_units, city)

func _select(unit: Unit) -> void:
	selected_units.append(unit)
	unit.counter.is_selected = true

func _deselect(unit: Unit) -> void:
	selected_units.erase(unit)
	unit.counter.is_selected = false

func _clear_selection() -> void:
	for unit in selected_units.duplicate():
		_deselect(unit)

# Closest of our units under the mouse, or null
func _get_own_unit_at(point: Vector2) -> Unit:
	var closest: Unit = null
	var closest_distance := INF
	for unit in roster.get_team_units(seats.local_team):
		var distance := point.distance_to(unit.counter.global_position)
		if unit.counter.contains_point(point) and distance < closest_distance:
			closest = unit
			closest_distance = distance
	return closest
