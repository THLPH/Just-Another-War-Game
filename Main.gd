# Main.gd
extends Node2D

const NODE_CLICK_RADIUS = 20.0
const STACK_SPACING = 24.0 # Gap between units parked in the same city

@onready var map = $MapManager

var selected_units: Array = []

func _ready():
	for unit in get_tree().get_nodes_in_group("units"):
		# Deferred so a whole group finishes moving out before we re-space the rest
		unit.parking_changed.connect(restack_units, CONNECT_DEFERRED)
	restack_units()

# Left click selects (Shift adds/removes), right click sends the selection to a city
func _unhandled_input(event):
	if not (event is InputEventMouseButton and event.pressed):
		return
	var click_pos = get_global_mouse_position()

	if event.button_index == MOUSE_BUTTON_LEFT:
		select_at(click_pos, event.shift_pressed)
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		order_selected_to(click_pos)

func select_at(click_pos: Vector2, add_to_selection: bool):
	var unit = get_unit_at(click_pos)

	if not add_to_selection:
		clear_selection()
	if unit == null:
		return

	if unit in selected_units:
		selected_units.erase(unit)
		unit.set_selected(false)
	else:
		selected_units.append(unit)
		unit.set_selected(true)

func clear_selection():
	for unit in selected_units:
		unit.set_selected(false)
	selected_units.clear()

func order_selected_to(click_pos: Vector2):
	var node_id = get_node_at(click_pos)
	if node_id == "":
		return
	for unit in selected_units:
		unit.order_move_to(node_id)

# Closest player unit under the mouse, or null
func get_unit_at(click_pos: Vector2):
	var closest = null
	var closest_dist = INF
	for unit in get_tree().get_nodes_in_group("units"):
		if unit.team != "player" or not unit.contains_point(click_pos):
			continue
		var dist = click_pos.distance_to(unit.get_counter_pos())
		if dist < closest_dist:
			closest = unit
			closest_dist = dist
	return closest

# ID of the city under the mouse, or "" if there isn't one
func get_node_at(click_pos: Vector2) -> String:
	for node_id in map.map_nodes:
		if click_pos.distance_to(map.map_nodes[node_id]["pos"]) <= NODE_CLICK_RADIUS:
			return node_id
	return ""

# Line up units parked in the same city so they don't hide each other
func restack_units():
	var parked = {}
	for unit in get_tree().get_nodes_in_group("units"):
		if not unit.is_moving:
			parked.get_or_add(unit.current_node, []).append(unit)

	for node_id in parked:
		var units = parked[node_id]
		for i in units.size():
			units[i].set_stack_offset(Vector2((i - (units.size() - 1) / 2.0) * STACK_SPACING, 0))
