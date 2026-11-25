extends Label
## Which side the player is on, and how close it is to winning.

@export var world_map: WorldMap
@export var seats: Seats
@export var victory: VictorySystem

func _ready() -> void:
	seats.local_team_changed.connect(_update)
	for city in world_map.cities:
		city.owner_changed.connect(func(_city: City): _update())
	_update()

func _update() -> void:
	if seats.local_team == null:
		text = "Click a city to pick your nation"
	else:
		text = "%s: %d cities (%d to win)" % [seats.local_team.display_name,
				world_map.get_team_cities(seats.local_team).size(), victory.get_cities_to_win()]
