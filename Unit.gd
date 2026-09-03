# Unit.gd
extends Node2D

@export var current_node: String = "london"
@export var speed: float = 160.0 # Pixels per second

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
	var raw_path = map_manager.find_path(current_node, target_node_id)
	if raw_path.size() > 1:
		raw_path.pop_front() # Remove starting node
		path_queue = raw_path
		start_next_leg()

func start_next_leg():
	if path_queue.size() > 0:
		var next_step = path_queue.pop_front()
		target_pos = map_manager.map_nodes[next_step]["pos"]
		current_node = next_step
		is_moving = true
	else:
		is_moving = false

func _process(delta):
	if is_moving:
		position = position.move_toward(target_pos, speed * delta)
		if position.distance_to(target_pos) < 2.0:
			position = target_pos
			start_next_leg()
