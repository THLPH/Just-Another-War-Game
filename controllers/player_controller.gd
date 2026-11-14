class_name PlayerController
extends Node2D
## Turns mouse input into selections and orders.
## Left click selects units and cities (Shift adds/removes units), right click sends the
## selected units to a city.

signal selected_city_changed

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var seats: Seats
@export var commands: Commands

var selected_units: Array[Unit] = []
var selected_city: City:
	set(value):
		if selected_city != null:
			selected_city.is_selected = false
		selected_city = value
		if selected_city != null:
			selected_city.is_selected = true
		selected_city_changed.emit()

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
		selected_city = _get_city_for_click(point, unit)
	if unit == null:
		return
	if unit in selected_units:
		_deselect(unit)
	else:
		_select(unit)

# Garrisons sit on top of their city, so clicking one shows the city too
func _get_city_for_click(point: Vector2, unit: Unit) -> City:
	if unit != null:
		return null if unit.is_moving() else unit.get_current_city()
	return world_map.get_city_at(point)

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
