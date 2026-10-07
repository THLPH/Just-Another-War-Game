# MapManager.gd
extends Node2D

# A dictionary holding our test map
var map_nodes = {
	"london": {
		"name": "London",
		"pos": Vector2(300, 300),
		"owner": "player",
		"neighbors": ["dover"]
	},
	"dover": {
		"name": "Dover",
		"pos": Vector2(550, 400),
		"owner": "neutral",
		"neighbors": ["london", "paris"]
	},
	"paris": {
		"name": "Paris",
		"pos": Vector2(800, 350),
		"owner": "bot",
		"neighbors": ["dover"]
	}
}

func _draw():
	# 1. Draw connecting roads (Edges)
	for node_id in map_nodes:
		var node_data = map_nodes[node_id]
		for neighbor_id in node_data["neighbors"]:
			var neighbor_data = map_nodes[neighbor_id]
			draw_line(node_data["pos"], neighbor_data["pos"], Color(0.4, 0.4, 0.4, 1.0), 3.0)
	
	# 2. Draw Cities/Provinces (Nodes)
	for node_id in map_nodes:
		var node_data = map_nodes[node_id]
		var color = Color.BLUE if node_data["owner"] == "player" else (Color.RED if node_data["owner"] == "bot" else Color.GRAY)
		draw_circle(node_data["pos"], 16.0, color)

# Hand a city over to a new owner and recolor it
func capture_node(node_id: String, new_owner: String):
	if map_nodes[node_id]["owner"] == new_owner:
		return
	map_nodes[node_id]["owner"] = new_owner
	queue_redraw()

# Simple BFS / Pathfinding on our node network
func find_path(start_node_id: String, target_node_id: String) -> Array:
	var queue = [[start_node_id]]
	var visited = [start_node_id]

	while queue.size() > 0:
		var path = queue.pop_front()
		var current = path[-1]

		if current == target_node_id:
			return path # Found shortest path of node IDs

		for neighbor in map_nodes[current]["neighbors"]:
			if neighbor not in visited:
				visited.append(neighbor)
				var new_path = path.duplicate()
				new_path.append(neighbor)
				queue.append(new_path)

	return [] # No path found
