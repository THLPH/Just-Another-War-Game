# Main.gd
extends Node2D

@onready var map = $MapManager
@onready var unit = $Unit

func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var click_pos = get_global_mouse_position()
		
		# Check if the player clicked on any node
		for node_id in map.map_nodes:
			var node_pos = map.map_nodes[node_id]["pos"]
			if click_pos.distance_to(node_pos) <= 20.0:
				print("Moving unit to: ", node_id)
				unit.order_move_to(node_id)
				break
