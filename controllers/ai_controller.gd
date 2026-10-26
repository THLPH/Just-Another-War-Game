class_name AIController
extends Node
## Plays a team: sends idle units to the nearest city it doesn't own.
## Gives the same orders a player can, so it never needs special rules.

@export var team: Team
@export var world_map: WorldMap
@export var roster: UnitRoster
## Seconds between decisions.
@export var think_interval: float = 1.5

func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = think_interval
	timer.autostart = true
	timer.timeout.connect(_think)
	add_child(timer)

func _think() -> void:
	for unit in roster.get_team_units(team):
		if unit.is_moving():
			continue
		var target := _get_nearest_target(unit.get_current_city())
		if target != null:
			unit.order_move_to(target)

func _get_nearest_target(from: City) -> City:
	var nearest: City = null
	var nearest_length := INF
	for city in world_map.cities:
		if city.owner_team == team:
			continue
		var route := world_map.find_route(from, city)
		var length := world_map.get_route_length(route)
		if not route.is_empty() and length < nearest_length:
			nearest = city
			nearest_length = length
	return nearest
