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
	clock.speed = GameClock.PAUSED # Time to look around and pick a nation
	for city_data in world_map.data.cities:
		var units := world_map.setup.get_starting_units(city_data)
		for type in units:
			for i in units[type]:
				roster.spawn(type, city_data.team, world_map.get_city(city_data.id))
