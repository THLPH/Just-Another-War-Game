extends Node2D
## Shows how far the selected aircraft can strike from where they're based.

const COLOR = Color(1.0, 1.0, 1.0, 0.5)

@export var world_map: WorldMap
@export var controller: PlayerController

var _rings: Dictionary[Vector2, float] = {}

func _process(_delta: float) -> void:
	var rings: Dictionary[Vector2, float] = {}
	for unit in controller.selected_units:
		if unit.type.flies:
			rings[unit.get_current_city().position] = unit.type.flight_radius_km / world_map.data.km_per_unit
	if rings != _rings:
		_rings = rings
		queue_redraw()

func _draw() -> void:
	for center in _rings:
		draw_arc(center, _rings[center], 0.0, TAU, 128, COLOR, -1.0)
