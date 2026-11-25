class_name Roads
extends Node2D
## Draws the road network.

const ROAD_COLOR = Color(0.1, 0.1, 0.1, 0.45)
const FERRY_COLOR = Color(0.85, 0.92, 1.0, 0.4)
const DASH_KM = 14.0

@export var world_map: WorldMap

func _draw() -> void:
	for road in world_map.data.roads:
		var from := world_map.get_city(road.from_id).position
		var to := world_map.get_city(road.to_id).position
		if road.is_ferry:
			draw_dashed_line(from, to, FERRY_COLOR, -1.0, DASH_KM / world_map.data.km_per_unit)
		else:
			draw_line(from, to, ROAD_COLOR, 3.0 / world_map.data.km_per_unit)
