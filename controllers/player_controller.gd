class_name PlayerController
extends Node2D
## Turns mouse input into selections and orders.
## Left click selects a stack or a city (Shift adds or removes a stack), right click sends
## the selected units to a city.

signal selection_changed
signal selected_city_changed

const FOCUS_ZOOM = 0.8

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var seats: Seats
@export var commands: Commands
@export var unit_display: UnitDisplay
@export var camera: MapCamera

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
	roster.unit_removed.connect(deselect)
	seats.local_team_changed.connect(_focus_on_capital)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			_select_at(get_global_mouse_position(), event.shift_pressed)
		MOUSE_BUTTON_RIGHT:
			_order_selected_to(get_global_mouse_position())

## Selects just these units.
func select(units: Array[Unit]) -> void:
	selected_units = units
	selection_changed.emit()

func deselect(unit: Unit) -> void:
	if unit in selected_units:
		selected_units.erase(unit)
		selection_changed.emit()

func _select_at(point: Vector2, add_to_selection: bool) -> void:
	var stack := unit_display.get_stack_at(point)
	var is_own := not stack.is_empty() and stack[0].team == seats.local_team
	if add_to_selection:
		if is_own:
			_toggle(stack)
		return
	selected_city = _get_city_for_click(point, stack)
	var units: Array[Unit] = []
	select(stack if is_own else units)

func _toggle(stack: Array[Unit]) -> void:
	var others := selected_units.filter(func(unit: Unit): return unit not in stack)
	var was_selected := others.size() < selected_units.size()
	select(others if was_selected else others + stack)

# Garrisons belong to their city, so clicking one shows the city too
func _get_city_for_click(point: Vector2, stack: Array[Unit]) -> City:
	if stack.is_empty() or stack[0].is_moving():
		return world_map.get_city_at(point)
	return stack[0].get_current_city()

func _order_selected_to(point: Vector2) -> void:
	var city := world_map.get_city_at(point)
	if city != null and not selected_units.is_empty():
		commands.request_move(selected_units, city)

func _focus_on_capital() -> void:
	var capital := world_map.get_capital(seats.local_team)
	if capital != null:
		camera.focus(capital.position, FOCUS_ZOOM)
