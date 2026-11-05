class_name AIController
extends Node
## Plays every team that has no player: sends idle units to the nearest city they don't own.
## Gives the same commands players do, so it never needs special rules.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var seats: Seats
@export var commands: Commands
## Seconds between decisions.
@export var think_interval: float = 1.5

func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = think_interval
	timer.autostart = true
	timer.timeout.connect(_think)
	add_child(timer)

func _think() -> void:
	for team in seats.get_ai_teams():
		for unit in roster.get_team_units(team):
			if unit.is_moving():
				continue
			var target := _get_nearest_target(team, unit.get_current_city())
			if target != null:
				commands.move(team, unit, target)

func _get_nearest_target(team: Team, from: City) -> City:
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
