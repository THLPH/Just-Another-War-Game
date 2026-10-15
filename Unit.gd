# Unit.gd
extends Node2D

signal parking_changed # Fired when we leave a city or stop in one

const HALF_SIZE = 10.0

@export var current_node: String = "london"
@export var team: String = "player"
@export var speed: float = 160.0 # Pixels per second

var next_node: String = "" # City we're heading to (empty when parked)
var path_queue: Array = []
var target_pos: Vector2
var is_moving: bool = false
var is_selected: bool = false
var stack_offset: Vector2 = Vector2.ZERO # Nudges the counter when sharing a city
@onready var map_manager = $"../MapManager"

# Join the group early so Main can find every unit in its _ready
func _enter_tree():
	add_to_group("units")

func _ready():
	# Make sure unit renders on top of the map lines/nodes
	z_index = 10 
	
	# Snap unit to its starting node position
	if map_manager and map_manager.map_nodes.has(current_node):
		position = map_manager.map_nodes[current_node]["pos"]

# Draw a visible unit counter (Yellow square with a border)
func _draw():
	var box = Rect2(stack_offset, Vector2.ZERO).grow(HALF_SIZE)
	draw_rect(box, Color(1.0, 0.85, 0.0, 1.0)) # Yellow box
	draw_rect(box, Color.BLACK, false, 2.0)     # Black border
	if is_selected:
		draw_rect(box.grow(2.0), Color.WHITE, false, 2.0) # Selection outline

func set_selected(selected: bool):
	is_selected = selected
	queue_redraw()

func set_stack_offset(offset: Vector2):
	stack_offset = offset
	queue_redraw()

# Where the counter is actually drawn
func get_counter_pos() -> Vector2:
	return global_position + stack_offset

func contains_point(point: Vector2) -> bool:
	return Rect2(get_counter_pos(), Vector2.ZERO).grow(HALF_SIZE + 2.0).has_point(point)

func order_move_to(target_node_id: String):
	# Mid-road, plan from the city we're heading to so we never leave the road
	var start_node = next_node if is_moving else current_node
	var path = map_manager.find_path(start_node, target_node_id)
	if path.is_empty():
		return # Can't get there

	path.pop_front() # Remove starting node

	# If the new route comes straight back down this road, turn around now
	if is_moving and path.size() > 0 and path[0] == current_node:
		current_node = next_node
		path_queue = path
		start_next_leg()
		return

	path_queue = path
	if not is_moving:
		start_next_leg()

func start_next_leg():
	var was_moving = is_moving
	if path_queue.size() > 0:
		next_node = path_queue.pop_front()
		target_pos = map_manager.map_nodes[next_node]["pos"]
		is_moving = true
	else:
		next_node = ""
		is_moving = false
	if is_moving != was_moving:
		parking_changed.emit()

func _process(delta):
	if is_moving:
		position = position.move_toward(target_pos, speed * delta)
		if position.distance_to(target_pos) < 2.0:
			position = target_pos
			current_node = next_node # Only counts once we've actually arrived
			map_manager.capture_node(current_node, team)
			start_next_leg()
