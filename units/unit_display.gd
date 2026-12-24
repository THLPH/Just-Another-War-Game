class_name UnitDisplay
extends Node
## Shows units that stand or march together as one counter, bordered by whose side they're on.
## Aircraft get their own, so they can be sent off separately.

const REFRESH_INTERVAL = 0.2
const PARKED_OFFSET = Vector2(0, -24) ## Above the city, so both can be clicked
const AIRCRAFT_OFFSET = Vector2(0, -48) ## Above the ground units
const SAME_STACK_KM = 5.0
const OWN_COLOR = Color(0.35, 1.0, 0.4)
const ENEMY_COLOR = Color(1.0, 0.2, 0.2)
const ALLY_COLOR = Color(0.3, 0.75, 1.0)
const OTHER_COLOR = Color.BLACK

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var seats: Seats
@export var diplomacy: Diplomacy
@export var controller: PlayerController

var _stacks: Array = [] # Each an Array of units, the first one carries the counter
var _until_refresh: float = 0.0

@onready var _km_per_unit: float = world_map.data.km_per_unit

func _ready() -> void:
	controller.selection_changed.connect(refresh)

func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		_until_refresh = REFRESH_INTERVAL
		refresh()

func refresh() -> void:
	var stacks := {}
	for unit in roster.units:
		stacks.get_or_add(_get_stack_key(unit), []).append(unit)
	_stacks = stacks.values()
	for stack in _stacks:
		_show_stack(stack)

## Units under a point, or empty.
func get_stack_at(point: Vector2) -> Array[Unit]:
	var units: Array[Unit] = []
	for stack in _stacks:
		# Units can die between refreshes
		if is_instance_valid(stack[0]) and stack[0].counter.contains_point(point):
			units.assign(stack.filter(func(unit: Variant): return is_instance_valid(unit)))
			return units
	return units

func _get_stack_key(unit: Unit) -> Array:
	return [unit.team, unit.type.flies, unit.movement.next_city,
			(unit.position * _km_per_unit / SAME_STACK_KM).round()]

func _show_stack(stack: Array) -> void:
	var first: Unit = stack[0]
	var health := 0.0
	for unit: Unit in stack:
		health += unit.health.get_fraction()
		unit.counter.visible = unit == first
	if first.is_moving():
		first.counter.position = Vector2.ZERO
	else:
		first.counter.position = AIRCRAFT_OFFSET if first.type.flies else PARKED_OFFSET
	first.counter.show_stack(first.team.color.lightened(0.25), _get_border_color(first.team),
			_get_main_symbol(stack), stack.size(),
			health / stack.size(), stack.any(func(unit: Unit): return not unit.supply.is_full()),
			stack.any(func(unit: Unit): return unit in controller.selected_units))

# The type there's most of
func _get_main_symbol(stack: Array) -> String:
	var counts: Dictionary[UnitType, int] = {}
	var main: UnitType = stack[0].type
	for unit: Unit in stack:
		counts[unit.type] = counts.get(unit.type, 0) + 1
		if counts[unit.type] > counts[main]:
			main = unit.type
	return main.symbol

func _get_border_color(team: Team) -> Color:
	if team == seats.local_team:
		return OWN_COLOR
	if diplomacy.is_allied(team, seats.local_team):
		return ALLY_COLOR
	return ENEMY_COLOR if diplomacy.is_at_war(team, seats.local_team) else OTHER_COLOR
