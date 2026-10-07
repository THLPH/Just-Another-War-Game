# Unit.gd
extends Node2D

@export var current_node: String = "london"
@export var team: String = "player"
@export var speed: float = 160.0 # Pixels per second

var next_node: String = "" # City we're heading to (empty when parked)
var path_queue: Array = []
var target_pos: Vector2
var is_moving: bool = false
@onready var map_manager = $"../MapManager"

func _ready():
	# Make sure unit renders on top of the map lines/nodes
	z_index = 10 
	
	# Snap unit to its starting node position
	if map_manager and map_manager.map_nodes.has(current_node):
		position = map_manager.map_nodes[current_node]["pos"]

# Draw a visible unit counter (Yellow square with a border)
func _draw():
	draw_rect(Rect2(-10, -10, 20, 20), Color(1.0, 0.85, 0.0, 1.0)) # Yellow box
	draw_rect(Rect2(-10, -10, 20, 20), Color.BLACK, false, 2.0)     # Black border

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
	if path_queue.size() > 0:
		next_node = path_queue.pop_front()
		target_pos = map_manager.map_nodes[next_node]["pos"]
		is_moving = true
	else:
		next_node = ""
		is_moving = false

func _process(delta):
	if is_moving:
		position = position.move_toward(target_pos, speed * delta)
		if position.distance_to(target_pos) < 2.0:
			position = target_pos
			current_node = next_node # Only counts once we've actually arrived
			map_manager.capture_node(current_node, team)
			start_next_leg()
