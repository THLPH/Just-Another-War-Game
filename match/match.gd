extends Node2D
## One war, on any map. Starts a new one or picks up a save, then opens the doors.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var seats: Seats
@export var clock: GameClock
@export var saver: WarSaver

func _ready() -> void:
	if multiplayer.is_server():
		if Network.save_path.is_empty():
			_start_new_war()
		else:
			saver.load_war(Network.save_path)
		seats.open()
	Network.notify_match_loaded()

func _start_new_war() -> void:
	for placement in world_map.unit_placements:
		for i in placement.count:
			roster.spawn(placement.type, placement.team, placement.city)
	if Network.is_dedicated:
		clock.speed = GameClock.PAUSED # Until the first player is here and ready
