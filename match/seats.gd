class_name Seats
extends Node
## Who's playing which team. Teams without a person are run by the AI, so when someone
## drops out the AI covers for them until they (or someone else) come back.

signal local_team_changed

@export var world_map: WorldMap

## The team played on this machine, or null when just watching.
var local_team: Team

# Host only, by network ID
var _team_by_player: Dictionary[int, Team] = {}

## Host only. Starts letting players in.
func open() -> void:
	multiplayer.peer_connected.connect(_seat_player)
	multiplayer.peer_disconnected.connect(_remove_player)
	if not Network.is_dedicated:
		_seat_player(multiplayer.get_unique_id())
	_pause_if_empty()

## Host only. Null for spectators.
func get_player_team(player_id: int) -> Team:
	return _team_by_player.get(player_id)

## Host only.
func get_ai_teams() -> Array[Team]:
	return world_map.teams.filter(func(team: Team): return team not in _team_by_player.values())

func _seat_player(player_id: int) -> void:
	var free_teams := get_ai_teams()
	if free_teams.is_empty():
		return # Full, so they can watch
	_team_by_player[player_id] = free_teams[0]
	_set_local_team.rpc_id(player_id, free_teams[0].resource_path)
	_pause_if_empty()

func _remove_player(player_id: int) -> void:
	_team_by_player.erase(player_id)
	_pause_if_empty()

# Keeps an empty dedicated server from playing the war without anyone
func _pause_if_empty() -> void:
	get_tree().paused = _team_by_player.is_empty()

@rpc("authority", "call_local", "reliable")
func _set_local_team(team_path: String) -> void:
	local_team = load(team_path)
	local_team_changed.emit()
