extends Node2D
## One match, on any map. Sets up the starting units and opens the doors.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var seats: Seats

func _ready() -> void:
	if multiplayer.is_server():
		_spawn_starting_units()
		seats.open()
	Network.notify_match_loaded()

func _spawn_starting_units() -> void:
	for placement in world_map.unit_placements:
		for i in placement.count:
			roster.spawn(placement.type, placement.team, placement.city)
